extends PanelContainer
class_name QuestJournalPanel

## Quest journal (J): active quests with progress, completed quests with the
## decision the player made.

const Trim := preload("res://scripts/hud_trim.gd")
const Faces := preload("res://scripts/face_atlas.gd")

var entry_list: VBoxContainer
var detail_box: VBoxContainer
var _detail_scroll: ScrollContainer
var tab: String = "main"
var tab_buttons: Dictionary = {}
var selected_id: String = ""
var _quests: QuestManager
var _player: PlayerCharacter
const TABS := [["main", "Сюжет"], ["side", "Побочные"], ["done", "Выполненные"], ["fish", "Рыбалка"], ["ach", "Достижения"], ["lore", "Летопись"], ["fac", "Фракции"]]
## The game's Achievements node (duck-typed to keep class references simple).
var achievements: Object
var lore_book: Object
## StoryDirector: chapters that wait for preparation show in the story tab.
var director: Object
## Investigations add their clues to their pages (set by SkywardGame).
static var mysteries: Object
var factions_ref: Object
## A quest was switched on or off for the tracker and the map.
signal tracking_changed

func _ready() -> void:
	position = Vector2(30, 18)
	custom_minimum_size = Vector2(580, 320)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiStyle.panel(false))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	box.add_child(top)
	var title := UiStyle.heading("Журнал")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	for entry in TABS:
		var button := Button.new()
		button.text = entry[1]
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(66, 18)
		button.add_theme_font_override("font", Trim.FONT)
		button.add_theme_font_size_override("font_size", 11)
		UiStyle.small_toggle(button)
		var tab_id: String = entry[0]
		button.pressed.connect(func() -> void: show_tab(tab_id))
		top.add_child(button)
		tab_buttons[tab_id] = button
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(row)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(210, 280)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	entry_list = VBoxContainer.new()
	entry_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	entry_list.add_theme_constant_override("separation", 5)
	scroll.add_child(entry_list)
	var detail_panel := PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_panel.add_theme_stylebox_override("panel", UiStyle.inset(UiStyle.SLOT_BG, UiStyle.SLOT_EDGE, 10))
	# Long entries scroll instead of stretching the window off the screen.
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(_detail_scroll)
	_detail_scroll.add_child(detail_panel)
	detail_box = VBoxContainer.new()
	detail_box.add_theme_constant_override("separation", 7)
	detail_panel.add_child(detail_box)
	visible = false

func show_tab(tab_id: String, focus_id: String = "") -> void:
	tab = tab_id
	selected_id = focus_id
	_detail_scroll.scroll_vertical = 0
	if _quests != null:
		populate(_quests, _player)

## Returns plain data so the journal can be tested without reading labels.
static func build_entries(quests: QuestManager) -> Dictionary:
	var active: Array[Dictionary] = []
	var completed: Array[Dictionary] = []
	for quest_id in quests.definitions:
		var definition: Dictionary = quests.definitions[quest_id]
		var state: Dictionary = quests.states.get(quest_id, {})
		if not bool(state.get("started", false)):
			continue
		var entry := {
			"id": str(quest_id),
			"title": str(definition.get("title", quest_id)),
			"description": str(definition.get("description", "")) + (("\n\n" + mysteries.journal_text(str(quest_id))) if mysteries != null and bool(definition.get("mystery", false)) and not mysteries.journal_text(str(quest_id)).is_empty() else ""),
			"progress": int(state.get("progress", 0)),
			"target": int(definition.get("target", 1)),
			"decision": "",
			"main": bool(definition.get("main", false)),
			"tracked": bool(state.get("tracked", true))
		}
		var choice_id := str(state.get("choice", ""))
		var choices: Variant = definition.get("choices", {})
		if not choice_id.is_empty() and choices is Dictionary and choices.has(choice_id):
			entry["decision"] = str(choices[choice_id].get("label", choice_id))
		if bool(state.get("completed", false)):
			completed.append(entry)
		else:
			active.append(entry)
	return {"active": active, "completed": completed}

func populate(quests: QuestManager, player: PlayerCharacter = null) -> void:
	_quests = quests
	if player != null:
		_player = player
	for tab_id in tab_buttons:
		(tab_buttons[tab_id] as Button).button_pressed = tab_id == tab
	for child in entry_list.get_children() + detail_box.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()
	if tab == "ach":
		_populate_achievements()
		return
	if tab == "fish":
		_populate_fishing()
		return
	if tab == "lore":
		_populate_lore()
		return
	if tab == "fac":
		_populate_factions()
		return
	var entries := build_entries(quests)
	var list: Array = entries["completed"] if tab == "done" else (entries["active"] as Array).filter(func(e: Dictionary) -> bool: return e["main"] == (tab == "main"))
	if tab == "main" and director != null:
		list = director.journal_entries() + list
	if list.is_empty():
		entry_list.add_child(UiStyle.section({"main": "Сюжетные задания", "side": "Побочные задания", "done": "Выполненные задания"}[tab]))
		entry_list.add_child(_wrapped({"main": "Поговорите с жителями, чтобы узнать, что случилось.", "side": "Ищите жителей с «!» над головой.", "done": "Здесь сохранятся ваши решения и награды."}[tab], UiStyle.MUTED))
		detail_box.add_child(MenuTabs.landscape(Rect2(0, 0, 1672, 941), 198))
		var empty := UiStyle.heading("Завершённых заданий пока нет" if tab == "done" else "Пока нет активных заданий", 14)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		detail_box.add_child(empty)
		return
	if selected_id.is_empty() or not list.any(func(e: Dictionary) -> bool: return e["id"] == selected_id):
		selected_id = str(list[0]["id"])
	for entry in list:
		var button := Button.new()
		var ready: bool = entry["progress"] >= entry["target"] and tab != "done"
		var badge := "ready_to_turn_in" if tab == "done" or ready else ("main_story" if entry["main"] else "side_quest")
		button.icon = WorldArt.texture("ui/hud/%s.png" % badge)
		UiStyle.fit_icon(button, 19)
		button.text = str(entry["title"])
		if tab != "done" and not ready and not entry["tracked"]:
			button.add_theme_color_override("icon_normal_color", Color("ffffff55"))
			button.text = "○ " + button.text
		button.tooltip_text = str(entry["title"])
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.toggle_mode = true
		button.button_pressed = entry["id"] == selected_id
		button.focus_mode = Control.FOCUS_NONE
		button.clip_text = true
		button.custom_minimum_size = Vector2(198, 24)
		button.add_theme_font_override("font", Trim.FONT)
		button.add_theme_font_size_override("font_size", 11)
		UiStyle.small_toggle(button)
		if ready:
			button.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
		var quest_id := str(entry["id"])
		button.pressed.connect(func() -> void:
			selected_id = quest_id
			_detail_scroll.scroll_vertical = 0
			populate(_quests, _player))
		entry_list.add_child(button)
	for entry in list:
		if entry["id"] == selected_id:
			_show_detail(entry, quests)

func _show_detail(entry: Dictionary, quests: QuestManager) -> void:
	var scene := Rect2(0, 106, 1672, 363) if entry["main"] else Rect2(0, 506, 1672, 363)
	var illustration := MenuTabs.landscape(scene, 76)
	Trim.mount(illustration)
	detail_box.add_child(illustration)
	var title := UiStyle.heading(str(entry["title"]), 16)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = 330
	detail_box.add_child(title)
	var giver := giver_name(str(entry["id"]))
	if not giver.is_empty():
		var line := HBoxContainer.new()
		var face := RegionCatalog.portrait_id(giver)
		if not face.is_empty():
			var portrait := UiStyle.icon("", 22)
			portrait.texture = Faces.get_face(face)
			portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			line.add_child(portrait)
		line.add_child(Trim.label(giver, 11, UiStyle.TEAL))
		detail_box.add_child(line)
	detail_box.add_child(_wrapped(StoryText.format(str(entry["description"])), UiStyle.TEXT, 330.0))
	var done := tab == "done"
	if not done:
		var target := int(entry["target"])
		if entry.get("gate", false):
			detail_box.add_child(UiStyle.label("Подготовка: %d / %d%s" % [entry["progress"], target, "  — глава открыта!" if entry.get("ready", false) else ""], 10, Color(0.6, 1.0, 0.6) if entry.get("ready", false) else UiStyle.TEXT))
		else:
			detail_box.add_child(UiStyle.label("Прогресс: %d / %d%s" % [entry["progress"], target, "  — можно сдать!" if entry["progress"] >= target else ""], 10, Color(0.6, 1.0, 0.6) if entry["progress"] >= target else UiStyle.TEXT))
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(330, 6)
		bar.show_percentage = false
		bar.max_value = target
		bar.value = int(entry["progress"])
		detail_box.add_child(bar)
		if entry.get("gate", false):
			return
		var track := Button.new()
		var tracked: bool = bool(entry.get("tracked", true))
		track.text = "✓ Отслеживается на карте и в трекере" if tracked else "Показать на карте и в трекере"
		track.focus_mode = Control.FOCUS_NONE
		track.custom_minimum_size = Vector2(330, 20)
		track.add_theme_font_override("font", Trim.FONT)
		track.add_theme_font_size_override("font_size", 11)
		UiStyle.small_toggle(track)
		track.toggle_mode = true
		track.button_pressed = tracked
		track.tooltip_text = "Скрыть задание с карты и из трекера. Запись останется в журнале." if tracked else "Отслеживать это задание."
		var quest_id := str(entry["id"])
		track.pressed.connect(func() -> void:
			quests.set_tracked(quest_id, not quests.is_tracked(quest_id))
			tracking_changed.emit()
			populate(_quests, _player))
		detail_box.add_child(track)
	var reward: Dictionary = quests.definitions.get(entry["id"], {}).get("reward", {})
	var rewards := HFlowContainer.new()
	rewards.add_theme_constant_override("h_separation", 12)
	if int(reward.get("experience", 0)) > 0:
		_reward(rewards, "ui/hud/experience.png", "%d опыта" % int(reward["experience"]))
	if int(reward.get("gold", 0)) > 0:
		_reward(rewards, "ui/hud/coins.png", "%d золота" % int(reward["gold"]))
	var items: Variant = reward.get("items", {})
	if items is Dictionary and _player != null:
		for item_id in items:
			var icon_id := str(_player.get_item_definition(str(item_id)).get("icon", item_id))
			_reward(rewards, "icons/%s.png" % icon_id, "%s ×%d" % [_player.get_item_name(str(item_id)), int(items[item_id])])
	if rewards.get_child_count() > 0:
		detail_box.add_child(UiStyle.section("Награда"))
		detail_box.add_child(rewards)
	else:
		rewards.free()
	if not str(entry["decision"]).is_empty():
		detail_box.add_child(_wrapped("Ваше решение: " + str(entry["decision"]), Color(0.85, 0.8, 0.95), 330.0))

func _reward(rewards: HFlowContainer, path: String, description: String) -> void:
	var line := HBoxContainer.new()
	line.add_child(UiStyle.icon(path, 16))
	line.add_child(UiStyle.label(description, 9, UiStyle.TITLE))
	rewards.add_child(line)

static var _givers: Dictionary = {}

static func giver_name(quest_id: String) -> String:
	if _givers.is_empty():
		var file := FileAccess.open("res://data/quest_givers.json", FileAccess.READ)
		if file != null:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary:
				for giver in parsed.values():
					for id in giver.get("quests", []):
						_givers[str(id)] = str(giver.get("speaker", ""))
	return str(_givers.get(quest_id, ""))

func _intro(title: String, description: String, scene: Rect2, progress: int = 0, total: int = 0) -> void:
	entry_list.add_child(MenuTabs.landscape(scene, 108))
	entry_list.add_child(UiStyle.heading(title, 15))
	if total > 0:
		entry_list.add_child(UiStyle.label("Открыто %d из %d" % [progress, total], 9, UiStyle.TEAL))
		var bar := ProgressBar.new()
		bar.custom_minimum_size.y = 5
		bar.show_percentage = false
		bar.max_value = total
		bar.value = progress
		entry_list.add_child(bar)
	entry_list.add_child(_wrapped(description, UiStyle.MUTED))

func _populate_achievements() -> void:
	var rows: Array = achievements.call("entries") if achievements != null else []
	var done := rows.filter(func(r: Dictionary) -> bool: return r["done"]).size()
	_intro("Достижения", "За каждое достижение дают золото. Охотьтесь на легенд ночью, ищите клады, выполняйте заказы.", Rect2(764, 95, 862, 441), done, rows.size())
	for row in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		line.add_child(UiStyle.icon("ui/hud/ready_to_turn_in.png" if row["done"] else "ui/hud/locked.png", 16, not row["done"]))
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 0)
		text.add_child(_wrapped("%s  %d/%d" % [row["title"], row["progress"], row["goal"]], UiStyle.TEAL if row["done"] else UiStyle.TEXT))
		text.add_child(_wrapped(str(row["description"]), UiStyle.MUTED))
		line.add_child(text)
		if row["gold"] > 0:
			line.add_child(UiStyle.icon("ui/hud/coins.png", 14))
			line.add_child(UiStyle.label(str(row["gold"]), 9, UiStyle.TITLE))
		detail_box.add_child(line)

func _populate_lore() -> void:
	var rows: Array = lore_book.call("entries") if lore_book != null else []
	var total: int = int(lore_book.call("total")) if lore_book != null else 0
	_intro("Летопись", "Рунические камни с историей мира стоят у дорог. Светящийся камень ещё не прочитан.", Rect2(128, 232, 900, 470), rows.size(), total)
	if rows.is_empty():
		detail_box.add_child(UiStyle.heading("Записей пока нет"))
		detail_box.add_child(_wrapped("Прочитайте надпись на руническом камне. Её текст сохранится в летописи.", UiStyle.MUTED, 320.0))
	for row in rows:
		detail_box.add_child(_wrapped("%s · %s" % [row["title"], RegionCatalog.display_name(str(row["region"]))], UiStyle.TITLE, 320.0))
		detail_box.add_child(_wrapped(str(row["text"]), UiStyle.TEXT, 320.0))

func _populate_factions() -> void:
	_intro("Фракции неба", "Поручения посланников поднимают репутацию, но соперники это замечают. С ранга «Друзья» открывается лавка, а «Союзники» получают подарок.", Rect2(584, 132, 900, 470))
	if factions_ref == null:
		return
	for faction_id in factions_ref.call("ids"):
		var value: int = int(factions_ref.call("value", faction_id))
		detail_box.add_child(UiStyle.label("%s — %s (%d)" % [factions_ref.call("name_of", faction_id), factions_ref.call("rank", faction_id), value], 11, Color(1.0, 0.9, 0.6) if value >= 25 else (Color(1.0, 0.55, 0.5) if value < 0 else UiStyle.TEXT)))
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(330, 6)
		bar.show_percentage = false
		bar.min_value = -100
		bar.max_value = 100
		bar.value = value
		detail_box.add_child(bar)
		var info: Dictionary = (factions_ref.get("data") as Dictionary).get(faction_id, {})
		detail_box.add_child(_wrapped("Посланник: %s" % str(info.get("speaker", "")), UiStyle.MUTED, 330.0))
	var fates: Object = factions_ref.get("game").get("fates") if factions_ref.get("game") != null else null
	if fates != null:
		detail_box.add_child(UiStyle.heading("Судьба островов", 14))
		for region_id in IslandFates.ISLANDS:
			var fate := str(fates.call("fate", region_id))
			detail_box.add_child(_wrapped("%s — %s" % [RegionCatalog.display_name(region_id), {"": "не решена", "restore": "кристалл восстановлен", "take": "сила забрана", "harmony": "третий путь"}.get(fate, fate)], Color(0.82, 0.85, 0.9), 330.0))

func _populate_fishing() -> void:
	var species: Dictionary = {}
	var file := FileAccess.open("res://data/fish.json", FileAccess.READ)
	if file != null:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary:
			species = parsed.get("species", {})
	var log: Dictionary = _player.fish_log if _player != null else {}
	_intro("Журнал рыбака", "Ищите круги на воде. Подойдите к берегу и нажмите E, чтобы начать рыбалку.", Rect2(703, 467, 900, 470), log.size(), species.size())
	detail_box.add_child(UiStyle.section("Улов"))
	for fish_id in species:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var caught := log.has(fish_id)
		row.add_child(UiStyle.icon("icons/%s.png" % fish_id, 15, not caught))
		var text := "???"
		if caught and _player != null:
			var entry: Dictionary = log[fish_id]
			text = "%s — поймано %d, рекорд %d см" % [_player.get_item_name(str(fish_id)), int(entry.get("count", 0)), int(entry.get("best", 0))]
		row.add_child(UiStyle.label(text, 9, UiStyle.TEXT if caught else UiStyle.MUTED))
		detail_box.add_child(row)

func _wrapped(value: String, color: Color, width: float = 196.0) -> Label:
	var label := Trim.label(value, 11, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(width, 0)
	return label
