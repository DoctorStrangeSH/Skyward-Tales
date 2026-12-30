extends VBoxContainer
class_name SkillsPage

## "Навыки" tab of the hero window. On top — the four slots of the action bar
## (drop targets); below — active skills as cards you drag onto a slot
## (or onto the bar at the bottom of the screen), passives on the right.
## Double click a card — into the first free slot; drag a slot out — clear it.

const Trim := preload("res://scripts/hud_trim.gd")

signal talents_requested
signal assign_requested(slot_index: int, skill_id: String)
signal detail_changed(text: String)

## skill_id -> its card (actives) or bool (passives).
var skill_rows: Dictionary = {}
var bar_slots: Array = []
var _player: PlayerCharacter
var _skills: CombatSkills

func populate(player: PlayerCharacter, skills: CombatSkills) -> void:
	_player = player
	_skills = skills
	for child in get_children():
		remove_child(child)
		child.queue_free()
	skill_rows.clear()
	bar_slots.clear()
	_build_skills()

func _set_detail(text: String) -> void:
	detail_changed.emit(text)

func _build_skills() -> void:
	add_theme_constant_override("separation", 4)
	# The bar strip.
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", UiStyle.inset(Color("2e1d24"), Color("79533e"), 5))
	add_child(strip)
	var strip_row := HBoxContainer.new()
	strip_row.add_theme_constant_override("separation", 6)
	strip.add_child(strip_row)
	var caption := VBoxContainer.new()
	caption.add_theme_constant_override("separation", 0)
	caption.custom_minimum_size = Vector2(180, 0)
	caption.add_child(UiStyle.heading("Панель навыков", 13))
	caption.add_child(Trim.label("Перетащите навык в ячейку 1–4", 10, UiStyle.MUTED))
	strip_row.add_child(caption)
	for index in PlayerCharacter.SKILL_SLOT_COUNT:
		var slot := SkillBarSlot.new()
		slot.slot_index = index
		slot.skill_id = str(_player.skill_slots[index]) if index < _player.skill_slots.size() else ""
		slot.dropped.connect(func(target: int, skill_id: String) -> void: assign_requested.emit(target, skill_id))
		slot.cleared.connect(func(target: int) -> void: assign_requested.emit(target, ""))
		slot.mouse_entered.connect(func() -> void:
			var id := slot.skill_id
			_set_detail("Ячейка %d: %s" % [slot.slot_index + 1, (_name(id) + " — перетащите из ячейки, чтобы убрать или поменять местами") if not id.is_empty() else "пусто"]))
		strip_row.add_child(slot)
		bar_slots.append(slot)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip_row.add_child(spacer)
	var talents := Button.new()
	talents.text = "Дерево талантов  [T]"
	talents.custom_minimum_size = Vector2(122, 22)
	talents.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	talents.focus_mode = Control.FOCUS_NONE
	talents.add_theme_font_override("font", Trim.FONT)
	talents.add_theme_font_size_override("font_size", 11)
	UiStyle.small_toggle(talents)
	talents.pressed.connect(func() -> void: talents_requested.emit())
	strip_row.add_child(talents)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(row)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(365, 0)
	left.add_theme_constant_override("separation", 2)
	row.add_child(left)
	left.add_child(UiStyle.heading("Активные навыки", 12))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(365, 190)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	scroll.add_child(grid)
	# Keep the current loadout in slot order, then ready abilities, then
	# lessons. A new archer should see their snare without scrolling.
	var actives := CombatSkills.actives()
	var available: Array[SkillCard] = []
	var lessons: Array[SkillCard] = []
	for skill_id in actives:
		var card := _active_card(str(skill_id), actives[skill_id])
		if _player.skill_slots.has(skill_id):
			continue
		if card.locked.is_empty():
			available.append(card)
		else:
			lessons.append(card)
	for id in _player.skill_slots:
		if skill_rows.has(id) and skill_rows[id].get_parent() == null:
			grid.add_child(skill_rows[id])
	for card in available + lessons:
		grid.add_child(card)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 2)
	row.add_child(right)
	right.add_child(UiStyle.heading("Пассивные · у наставников" if _player.skills_need_learning else "Пассивные · с уровнем", 12))
	var passive_scroll := ScrollContainer.new()
	passive_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	passive_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(passive_scroll)
	var passive_list := VBoxContainer.new()
	passive_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	passive_list.add_theme_constant_override("separation", 2)
	passive_scroll.add_child(passive_list)
	var passives := CombatSkills.passives()
	for passive_id in passives:
		passive_list.add_child(_passive_row(str(passive_id), passives[passive_id]))

func _name(skill_id: String) -> String:
	return str(CombatSkills.actives().get(skill_id, {}).get("name", skill_id))

func _active_card(skill_id: String, data: Dictionary) -> Control:
	var reason := _skills.lock_reason(skill_id) if _skills != null else ""
	if reason == "Не изучено":
		var teacher := Trainers.teacher_of(skill_id)
		reason = ("Учит: " + teacher) if not teacher.is_empty() else "Придёт с пробуждением магии"
	var card := SkillCard.new()
	var stats := data.duplicate()
	if CombatSkills.is_spell(skill_id) and _skills != null:
		var spell: Dictionary = _skills.game.spell_definitions.get(skill_id, {})
		stats["mana"] = int(spell.get("mana_cost", 0))
		stats["cooldown"] = float(spell.get("cooldown", 0.25)) * _player.get_cooldown_multiplier()
	else:
		stats["cooldown"] = float(stats.get("cooldown", 0.0)) * _player.get_skill_cooldown_multiplier()
	card.setup(skill_id, stats, reason, _player.skill_slots.has(skill_id))
	card.double_clicked.connect(func(id: String) -> void:
		var target := _player.skill_slots.find("")
		if target < 0:
			target = 0
		assign_requested.emit(target, id))
	card.mouse_entered.connect(func() -> void:
		var extra := "  ·  перетащите на панель или дважды щёлкните" if reason.is_empty() else "  ·  " + reason
		_set_detail("%s — %s%s" % [str(data.get("name", skill_id)), str(data.get("description", "")), extra]))
	skill_rows[skill_id] = card
	return card

func _passive_row(passive_id: String, data: Dictionary) -> Control:
	var active := _player.has_passive(passive_id)
	var known := _player.knows(passive_id)
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UiStyle.inset(Color("412829") if active else UiStyle.SLOT_BG, Color("a46c40") if active else Color("725540")))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 4)
	row.add_child(line)
	line.add_child(UiStyle.icon(CombatSkills.icon_path(passive_id), 18, not active))
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(text)
	var state := "изучено" if active else "ур. %d" % int(data.get("level", 1))
	if not known and not active:
		var teacher := Trainers.teacher_of(passive_id)
		state = "учит: %s · %s" % [teacher.get_slice(",", 0), state]
		row.mouse_entered.connect(func() -> void:
			_set_detail("%s — %s  ·  Учит: %s" % [data.get("name", passive_id), data.get("description", ""), teacher]))
	var title := Trim.label("%s  ·  %s" % [str(data.get("name", passive_id)), state], 10, UiStyle.TEAL if active else UiStyle.MUTED)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(title)
	var description := Trim.label(str(data.get("description", "")), 10, UiStyle.MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size = Vector2(170, 0)
	text.add_child(description)
	skill_rows[passive_id] = active
	return row
