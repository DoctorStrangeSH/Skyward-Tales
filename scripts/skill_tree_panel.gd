extends PanelContainer
class_name SkillTreePanel

## The hero's path, learnable talent branches, and elemental codex.
const Calling := preload("res://scripts/calling.gd")
const Trim := preload("res://scripts/hud_trim.gd")
const ICONS := {
	"fire_power": "skill_fireball", "lingering_flame": "skill_imbue", "kindling": "skill_fire_wave",
	"frost_lore": "skill_frostbolt", "deep_chill": "skill_crystal_totem", "frost_armor": "skill_ice_wall",
	"storm_focus": "skill_ball_lightning", "arc_reach": "skill_chain_lightning", "overcharge": "skill_shockwave",
	"vitality": "health_potion", "mana_well": "mana_potion", "arcane_power": "skill_ball_lightning",
	"swift_cast": "skill_book", "second_wind": "wind_rune", "light_step": "skill_fleet",
	"herbalist": "healroot", "treasure_hunter": "skill_treasure_sense",
	"blade_mastery": "skill_slash", "keen_edge": "skill_keen_eye", "whirl_master": "skill_blade_wave",
	"executioner": "skill_lifeblood", "cleave": "skill_shockwave", "static_blade": "skill_chain_lightning",
	"iron_skin": "skill_toughness", "battle_rhythm": "skill_war_cry", "bloodthirst": "skill_lifeblood",
	"counter": "guard_shield", "stone_stance": "skill_steady_hand", "reflect": "skill_guardian_oath",
}

signal learn_requested(skill_id: String)
signal trait_requested(tier: int, path: String)
signal reset_requested
signal keystone_requested

## Codex of elemental combos (ElementalCombos), shown on its own tab.
var combos: Object
var reset_button: Button
var keystone_button: Button
var keystone_line: Label

var header: Label
var columns: HBoxContainer
var detail: Label
var buttons: Dictionary = {}
var group: String = "warrior"
var group_bar: HBoxContainer
var _player: PlayerCharacter

var trait_buttons := {}
var _portrait: TextureRect
var _identity: Label
var _tabs := {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiStyle.panel(false, 9))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	box.add_child(row)
	_portrait = UiStyle.icon("", 30)
	_portrait.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	row.add_child(_portrait)
	_identity = Trim.label("", 14, UiStyle.TITLE)
	_identity.size_flags_horizontal = SIZE_EXPAND_FILL
	_identity.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(_identity)
	header = Trim.label("", 12, UiStyle.TEAL)
	row.add_child(header)
	group_bar = HBoxContainer.new()
	group_bar.add_theme_constant_override("separation", 4)
	box.add_child(group_bar)
	_tab("path", "Путь")
	for entry in SkillTree.GROUPS:
		_tab(entry.id, entry.name)
	_tab("combos", "Комбинации")
	reset_button = _button(10)
	reset_button.custom_minimum_size = Vector2(158, 21)
	reset_button.pressed.connect(func() -> void: reset_requested.emit())
	_explain(reset_button, "Книга забвения сбрасывает навыки и ключевые таланты. Очки и Печати Неба вернутся.\nКнигу дают за первую легенду ночи, за победы в Башне или в обмен на 14 печатей испытаний.")
	group_bar.add_child(reset_button)
	columns = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 7)
	columns.custom_minimum_size.y = 193
	box.add_child(columns)
	detail = Trim.label("", 11, UiStyle.TEXT)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size.y = 27
	detail.max_lines_visible = 2
	box.add_child(detail)
	var keystone_row := HBoxContainer.new()
	keystone_row.add_theme_constant_override("separation", 6)
	box.add_child(keystone_row)
	keystone_line = Trim.label("", 10, UiStyle.GOLD)
	keystone_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	keystone_line.max_lines_visible = 2
	keystone_line.size_flags_horizontal = SIZE_EXPAND_FILL
	keystone_line.mouse_filter = MOUSE_FILTER_PASS
	keystone_row.add_child(keystone_line)
	keystone_button = _button(11)
	keystone_button.custom_minimum_size = Vector2(159, 22)
	keystone_button.pressed.connect(func() -> void: keystone_requested.emit())
	keystone_row.add_child(keystone_button)
	visible = false

func _button(px: int) -> Button:
	var button := Button.new()
	button.add_theme_font_override("font", Trim.FONT)
	button.add_theme_font_size_override("font_size", px)
	UiStyle.small_toggle(button)
	return button

func _tab(id: String, title: String) -> void:
	var tab := _button(12)
	tab.text = title
	tab.toggle_mode = true
	tab.custom_minimum_size.y = 21
	tab.size_flags_horizontal = SIZE_EXPAND_FILL
	tab.pressed.connect(show_group.bind(id))
	group_bar.add_child(tab)
	_tabs[id] = tab

func _explain(button: Button, text: String) -> void:
	button.mouse_entered.connect(func() -> void: detail.text = text)
	button.focus_entered.connect(func() -> void: detail.text = text)

func arena_stars(player: PlayerCharacter) -> int:
	var arena := player.get_parent()
	return int(arena.stars.available()) if arena != null and arena.get("stars") != null else 0

func show_group(group_id: String) -> void:
	group = group_id
	if _player != null:
		populate(_player)

func populate(player: PlayerCharacter) -> void:
	_player = player
	for id in _tabs:
		_tabs[id].button_pressed = id == group
	var pending := player.pending_traits()
	_tabs.path.text = "Путь   +%d" % pending if pending > 0 else "Путь"
	_tabs.path.add_theme_color_override("font_color", UiStyle.TEAL if pending > 0 else UiStyle.MUTED)
	_portrait.texture = Calling.portrait(player.calling, player.hero_gender)
	_identity.text = "%s   ·   %s   ·   Ур. %d" % [player.hero_name, Calling.title(player.calling), player.level]
	header.text = "Опыт  %d / %d      Очки  %d      Печати Неба  %d" % [player.experience, player.experience_to_next, SkillTree.available_points(player), SkillTree.seals(player)]
	reset_button.text = "Сброс   ·   книга (%d) + %d зол." % [SkillTree.tomes(player), SkillTree.reset_cost(player)]
	reset_button.disabled = (SkillTree.spent_points(player) <= 0 and player.keystones.is_empty()) or SkillTree.tomes(player) <= 0
	for child in columns.get_children():
		columns.remove_child(child)
		child.queue_free()
	buttons.clear()
	trait_buttons.clear()
	detail.text = "Золотая рамка отмечает доступный навык. Для высшего ранга ветви нужна Печать Неба.\nНаведите на навык, чтобы узнать эффект и условия изучения."
	var chosen: Array[String] = []
	var tiers := Keystones.TIERS.keys()
	tiers.sort()
	var due := 0
	for tier in tiers:
		var id := str(player.keystones.get(str(tier), ""))
		if not id.is_empty():
			chosen.append("%s (ур. %d)" % [Keystones.name_of(id), int(tier)])
		elif player.level >= int(tier) and due == 0:
			due = int(tier)
	keystone_line.text = ("Ключевые таланты: " + ", ".join(chosen)) if not chosen.is_empty() else "Ключевые таланты открываются на 5-м, 10-м и 15-м уровнях."
	keystone_button.visible = due > 0
	var free_stars := int(arena_stars(player))
	var arena := player.get_parent()
	if arena != null and arena.get("mastery") != null:
		keystone_line.text += "\n" + str(arena.mastery.summary())
	if arena != null and arena.get("stars") != null:
		keystone_line.text += "\n" + str(arena.stars.summary())
	if arena != null and arena.get("joint") != null and not str(arena.joint.summary()).is_empty():
		keystone_line.text += "\n" + str(arena.joint.summary())
	keystone_line.tooltip_text = keystone_line.text
	keystone_button.text = "Ключевой талант   ·   ур. %d" % due
	if due == 0 and free_stars > 0:
		keystone_button.visible = true
		keystone_button.text = "★ Звёзды мастерства: %d" % free_stars
	if group == "combos":
		_populate_combos()
		return
	if group == "path":
		_populate_path()
		return
	var defs := SkillTree.definitions()
	for branch in SkillTree.BRANCHES:
		if branch.group != group:
			continue
		var column := _column(branch.name, branch.color)
		for skill_id in SkillTree.branch_skills(branch.id):
			column.add_child(_skill_button(player, skill_id, defs[skill_id], branch.color))

func _column(title: String, accent: Color) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 2)
	columns.add_child(column)
	var caption := Trim.label(title, 13, accent)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(caption)
	return column

func _populate_path() -> void:
	detail.text = "На каждом из четырёх уровней выберите одну черту из трёх. Следующий выбор можно сделать в другой ветви.\nМеняйте черты бесплатно в любое время. Призвание и очки навыков сохранятся."
	for id in Calling.IDS:
		var path: Dictionary = Calling.PATHS[id]
		var column := _column(path.title, path.color)
		for tier in Calling.MILESTONES:
			column.add_child(_trait_button(tier, id, path.color))

func _trait_button(tier: int, id: String, accent: Color) -> Button:
	var entry: Array = Calling.TRAITS[tier][id]
	var chosen := _player.has_trait(tier, id)
	var unlocked := _player.level >= tier
	var button := _button(11)
	button.custom_minimum_size.y = 42
	button.disabled = not unlocked
	_style_node(button, accent, chosen, unlocked and not _player.path_choices.has(str(tier)))
	var icon := UiStyle.icon("icons/%s.png" % entry[2], 25)
	icon.position = Vector2(6, 8)
	icon.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.add_child(icon)
	var title := Trim.label(entry[0], 12, accent if chosen else UiStyle.TEXT)
	title.position = Vector2(36, 2)
	button.add_child(title)
	var status := Trim.label("✓" if chosen else "Ур. %d" % tier, 10, UiStyle.TEAL if chosen else UiStyle.GOLD)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.position = Vector2(149, 3)
	status.size.x = 39
	button.add_child(status)
	var effect := Trim.label(entry[1], 10, UiStyle.MUTED)
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect.size = Vector2(154, 25)
	effect.position = Vector2(36, 16)
	button.add_child(effect)
	if not unlocked:
		button.modulate = Color("c6ab98")
	var note := "Откроется на уровне %d." % tier
	if unlocked:
		note = "Черта выбрана." if chosen else "Нажмите, чтобы выбрать. Заменить черту можно бесплатно."
	_explain(button, "Ур. %d   ·   %s    —    %s\n%s" % [tier, entry[0], entry[1], note])
	button.pressed.connect(func() -> void: trait_requested.emit(tier, id))
	trait_buttons["%d/%s" % [tier, id]] = button
	return button

func _populate_combos() -> void:
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(584, 0)
	column.add_theme_constant_override("separation", 3)
	columns.add_child(column)
	column.add_child(_label("Стихии и клинок усиливают друг друга. Наложите эффект — и ударьте другой стихией или мечом.", 9, Color(0.85, 0.88, 0.95)))
	var entries: Array = combos.codex() if combos != null else []
	for entry in entries:
		var seen := bool(entry["seen"])
		var row := _label("%s  %s — %s. %s" % ["✦" if seen else "?", str(entry["name"]) if seen else "???", str(entry["recipe"]), str(entry["text"]) if seen else "Откройте в бою."], 9, Color(1.0, 0.88, 0.6) if seen else Color(0.6, 0.62, 0.7))
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.custom_minimum_size = Vector2(584, 0)
		column.add_child(row)
	detail.text = "Открыто комбинаций: %d из %d. «Зачарованный клинок» (умение с 6 ур.) даёт мечу стихию выбранного заклинания." % [entries.filter(func(e: Dictionary) -> bool: return e["seen"]).size(), entries.size()]

func _skill_button(player: PlayerCharacter, skill_id: String, definition: Dictionary, color: Color) -> Button:
	var rank := SkillTree.rank(player, skill_id)
	var max_rank := int(definition.get("max_rank", 1))
	var seal := bool(definition.get("seal", false))
	var button := _button(11)
	button.text = str(definition.name)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.icon = UiStyle.Atlas.icon("icons/%s.png" % ICONS.get(skill_id, "sky_seal"))
	button.add_theme_constant_override("icon_max_width", 16)
	button.add_theme_constant_override("h_separation", 5)
	button.custom_minimum_size.y = 20 if group == "warrior" else 39
	button.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var reason := SkillTree.block_reason(player, skill_id)
	_style_node(button, color, rank > 0, reason.is_empty())
	var counter := Trim.label("%s%d / %d" % ["✦  " if seal else "", rank, max_rank], 10, color if rank > 0 else UiStyle.MUTED)
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	counter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	counter.size = Vector2(48, button.custom_minimum_size.y)
	counter.position.x = 139
	button.add_child(counter)
	var status := "Нажмите, чтобы изучить." if reason.is_empty() else reason
	_explain(button, "%s   ·   %s\n%s" % [button.text, definition.description, status])
	button.pressed.connect(func() -> void: learn_requested.emit(skill_id))
	buttons[skill_id] = button
	return button

func _style_node(button: Button, accent: Color, learned: bool, available: bool) -> void:
	var edge := UiStyle.GOLD if available else (accent if learned else UiStyle.SLOT_EDGE)
	var fill := Color("3f262a") if available else UiStyle.SLOT_BG
	if learned:
		fill = Color("2d1a21").lerp(accent, 0.21)
	var box := UiStyle.inset(fill, edge, 1)
	box.content_margin_left = 5
	button.add_theme_stylebox_override("normal", box)
	button.add_theme_stylebox_override("disabled", box)
	var hover := box.duplicate() as StyleBoxFlat
	hover.bg_color = fill.lightened(0.13)
	hover.border_color = UiStyle.TEAL
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_color_override("font_color", UiStyle.TEXT if learned or available else UiStyle.MUTED)

func _label(text: String, px: int, color: Color) -> Label:
	return Trim.label(text, px + 2, color)
