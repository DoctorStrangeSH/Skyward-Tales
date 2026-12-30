extends Control
class_name TitleMenu

const GAME_SCENE := "res://scenes/main.tscn"
const EveningSky := preload("res://scripts/title_sky.gd")
const Logo := preload("res://scripts/title_logo.gd")
const MenuOption := preload("res://scripts/title_option.gd")
const Calling := preload("res://scripts/calling.gd")

var continue_button: Button
var menu_column: VBoxContainer
var creation: HeroCreationPanel
var slots_frame: PanelContainer
var slots_box: VBoxContainer
var settings_frame: PanelContainer
var _settings_back: Button
var _menu_frame: CenterContainer
var _overlay: ColorRect
var _new_game: Button
var _next_circle: Button
var _slot_mode := "load"
var _confirm := ""
var _pending_slot := 0
var _last_option: Button
static var _display_applied := false

func _enter_tree() -> void:
	if DisplayServer.get_name() == "headless":
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP

func _ready() -> void:
	get_tree().paused = false
	GameAudio.music("title")
	if not _display_applied:
		_display_applied = true
		GameSettings.apply_display()
	if "--smoke" in OS.get_cmdline_user_args():
		get_tree().change_scene_to_file.call_deferred(GAME_SCENE)
	add_child(EveningSky.new())
	_menu_frame = CenterContainer.new()
	_menu_frame.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_menu_frame.offset_left = 4
	_menu_frame.offset_right = 284
	_menu_frame.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_menu_frame)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 13)
	_menu_frame.add_child(stack)
	stack.add_child(Logo.new())
	menu_column = VBoxContainer.new()
	menu_column.size_flags_horizontal = SIZE_SHRINK_CENTER
	menu_column.add_theme_constant_override("separation", 6)
	stack.add_child(menu_column)
	continue_button = _add_button("Продолжить", _continue_game)
	_new_game = _add_button("Новая игра", _show_slots.bind("new"))
	_next_circle = _add_button("Новая игра+", _start_ng_plus)
	_add_button("Сохранения", _show_slots.bind("load"))
	_add_button("Настройки", _show_settings)
	_add_button("Выход", _exit_game)
	var version := UiStyle.label("v" + str(ProjectSettings.get_setting("application/config/version", "dev")), 8, Color("f5dbb6bb"))
	add_child(version)
	version.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	version.offset_left = 10
	version.offset_right = 65
	version.offset_top = -20
	version.offset_bottom = -7
	_overlay = ColorRect.new()
	_overlay.color = Color("1a0e19b8")
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	_build_slots(center)
	_build_settings(center)
	creation = HeroCreationPanel.new()
	creation.confirmed.connect(_begin_adventure)
	creation.cancelled.connect(_back_to_menu)
	center.add_child(creation)
	_back_to_menu()

func _add_button(label: String, callback: Callable) -> Button:
	var button := MenuOption.new()
	button.text = label
	button.pressed.connect(func() -> void:
		GameAudio.play("ui", -8.0)
		_last_option = button
		callback.call())
	menu_column.add_child(button)
	return button

func _unhandled_input(event: InputEvent) -> void:
	if _overlay.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back_to_menu()

func _start_new() -> void:
	_menu_frame.hide()
	menu_column.hide()
	slots_frame.hide()
	_overlay.show()
	creation.show()
	(creation.female_button if creation.gender == "f" else creation.male_button).grab_focus()

func _back_to_menu() -> void:
	_pending_slot = 0
	_overlay.hide()
	creation.hide()
	slots_frame.hide()
	settings_frame.hide()
	menu_column.show()
	_menu_frame.show()
	# Refresh after slot deletion without rebuilding the scene or restarting the music.
	var latest := SaveSystem.latest_slot()
	continue_button.disabled = latest == 0
	continue_button.visible = latest != 0
	_next_circle.hide()
	if latest != 0:
		var summary := SaveSystem.slot_summary(latest)
		continue_button.tooltip_text = "Слот %d · %s, ур. %d" % [latest, summary["name"], summary["level"]]
		if summary["ending"]:
			_next_circle.text = "Новая игра+ (круг %d)" % (int(summary["ng"]) + 1)
			_next_circle.show()
	if _last_option != null and _last_option.is_visible_in_tree():
		_last_option.grab_focus()
	elif latest != 0:
		continue_button.grab_focus()
	else:
		_new_game.grab_focus()

func _build_slots(center: CenterContainer) -> void:
	slots_frame = PanelContainer.new()
	slots_frame.add_theme_stylebox_override("panel", UiStyle.panel(true, 20))
	center.add_child(slots_frame)
	slots_box = VBoxContainer.new()
	slots_box.add_theme_constant_override("separation", 6)
	slots_box.custom_minimum_size = Vector2(368, 0)
	slots_frame.add_child(slots_box)

func _show_slots(mode: String) -> void:
	_slot_mode = mode
	_confirm = ""
	_menu_frame.hide()
	_overlay.show()
	slots_frame.show()
	_fill_slots()

func _fill_slots(focus_slot: int = 0) -> void:
	for child in slots_box.get_children():
		slots_box.remove_child(child)
		child.queue_free()
	var new_game := _slot_mode == "new"
	var heading := UiStyle.heading("Новая игра" if new_game else "Сохранения", 20)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slots_box.add_child(heading)
	var description := UiStyle.label("Выберите ячейку для нового героя" if new_game else "Выберите сохранённую игру", 9, UiStyle.MUTED)
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slots_box.add_child(description)
	var first: Button
	for slot in range(1, SaveSystem.SLOTS + 1):
		var summary := SaveSystem.slot_summary(slot)
		var empty := summary.is_empty()
		var key := "%s:%d" % [_slot_mode, slot]
		var del_key := "del:%d" % slot
		var cell := PanelContainer.new()
		cell.add_theme_stylebox_override("panel", UiStyle.inset(UiStyle.SLOT_BG, UiStyle.SLOT_EDGE, 6))
		cell.custom_minimum_size = Vector2(0, 47)
		slots_box.add_child(cell)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		cell.add_child(row)
		var number := UiStyle.heading("%02d" % slot, 14)
		number.custom_minimum_size.x = 18
		row.add_child(number)
		var portrait := UiStyle.icon("ui/hud/waystone_open.png" if empty else "", 32, empty)
		if not empty:
			portrait.texture = Calling.portrait(summary["calling"], summary["gender"])
			portrait.texture_filter = TEXTURE_FILTER_LINEAR
		row.add_child(portrait)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.add_theme_constant_override("separation", 3)
		row.add_child(info)
		if empty:
			info.add_child(UiStyle.label("Свободная ячейка", 11, UiStyle.MUTED))
		else:
			var circle := " · круг %d" % (int(summary["ng"]) + 1) if int(summary["ng"]) > 0 else ""
			info.add_child(UiStyle.label("%s · ур. %d%s" % [summary["name"], summary["level"], circle], 11, UiStyle.TEXT))
			var when := Time.get_datetime_string_from_unix_time(int(float(summary["saved_at"])) + int(Time.get_time_zone_from_system().get("bias", 0)) * 60, true)
			info.add_child(UiStyle.label(RegionCatalog.display_name(str(summary["region"])), 9, UiStyle.TEAL))
			info.add_child(UiStyle.label(when.substr(0, 16), 8, UiStyle.MUTED))
		var main := Button.new()
		main.custom_minimum_size = Vector2(96, 24)
		main.size_flags_vertical = SIZE_SHRINK_CENTER
		if new_game:
			main.text = "Начать здесь" if empty else ("Точно?" if _confirm == key else "Перезаписать")
			main.pressed.connect(func() -> void:
				if not empty and _confirm != key:
					_confirm = key
					_fill_slots(slot)
					return
				_pending_slot = slot
				_start_new())
		else:
			main.text = "Играть" if not empty else "Пусто"
			main.disabled = empty
			main.pressed.connect(_continue_slot.bind(slot))
		row.add_child(main)
		if not main.disabled and (first == null or focus_slot == slot):
			first = main
		if not empty:
			var drop := Button.new()
			drop.text = "Удалить?" if _confirm == del_key else "Удалить"
			drop.tooltip_text = "Удалить сохранение (нужно нажать дважды)"
			drop.add_theme_color_override("font_color", Color("ffac98"))
			drop.size_flags_vertical = SIZE_SHRINK_CENTER
			drop.custom_minimum_size = Vector2(58, 24)
			drop.pressed.connect(func() -> void:
				if _confirm != del_key:
					_confirm = del_key
				else:
					SaveSystem.delete_slot(slot)
					_confirm = ""
				_fill_slots(slot))
			row.add_child(drop)
			if _confirm == del_key:
				first = drop
	var back := _back_button(slots_box)
	if first == null:
		description.text = "Пока нет сохранённых приключений"
		first = back
	first.grab_focus()

func _back_button(box: VBoxContainer) -> Button:
	var back := Button.new()
	back.text = "Назад"
	back.custom_minimum_size = Vector2(106, 20)
	back.size_flags_horizontal = SIZE_SHRINK_CENTER
	back.pressed.connect(_back_to_menu)
	box.add_child(back)
	return back

func _continue_slot(slot: int) -> void:
	if SaveSystem.slot_summary(slot).is_empty():
		return
	get_tree().set_meta("skyward_slot", slot)
	get_tree().set_meta("skyward_continue", true)
	get_tree().change_scene_to_file(GAME_SCENE)

func _build_settings(center: CenterContainer) -> void:
	settings_frame = PanelContainer.new()
	settings_frame.add_theme_stylebox_override("panel", UiStyle.panel(true, 17))
	center.add_child(settings_frame)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	settings_frame.add_child(box)
	var title := UiStyle.heading("Настройки", 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(SettingsPanel.new())
	_settings_back = _back_button(box)

func _show_settings() -> void:
	_menu_frame.hide()
	_overlay.show()
	settings_frame.show()
	_settings_back.grab_focus()

func _begin_adventure(hero_name: String, gender: String) -> void:
	# Cancelling hero creation must leave the previous save intact.
	if _pending_slot > 0:
		SaveSystem.delete_slot(_pending_slot)
		get_tree().set_meta("skyward_slot", _pending_slot)
	get_tree().set_meta("skyward_continue", false)
	get_tree().set_meta("skyward_new_hero", {"name": hero_name, "gender": gender, "calling": creation.calling})
	get_tree().change_scene_to_file(GAME_SCENE)

## Этап 18 «Новая игра+»: after either ending the hero starts the story anew
## keeping level, skills, gear, gold and achievements; the world is tougher
## and pays more. Empty when the save has not reached an ending.
static func ng_plus_seed(save: Dictionary) -> Dictionary:
	if save.is_empty() or not save.get("world", {}) is Dictionary:
		return {}
	var world: Dictionary = save["world"]
	var flags: Variant = world.get("story_flags", {})
	if not flags is Dictionary or not ((flags as Dictionary).has("ending_restore") or (flags as Dictionary).has("ending_lower")):
		return {}
	return {"player": save.get("player", {}), "ng": int(world.get("ng_plus", 0)), "achievements": world.get("achievements", {}),
		"lore": world.get("lore", {}), "discovered": world.get("discovered", {})}

func _start_ng_plus() -> void:
	var slot := maxi(1, SaveSystem.latest_slot())
	var seed := ng_plus_seed(SaveSystem.load_latest(SaveSystem.slot_path(slot)))
	if seed.is_empty():
		return
	get_tree().set_meta("skyward_slot", slot)
	get_tree().set_meta("skyward_continue", false)
	get_tree().set_meta("skyward_ng_plus", seed)
	get_tree().change_scene_to_file(GAME_SCENE)

func _continue_game() -> void:
	var slot := SaveSystem.latest_slot()
	if slot > 0:
		_continue_slot(slot)

func _exit_game() -> void:
	get_tree().quit()
