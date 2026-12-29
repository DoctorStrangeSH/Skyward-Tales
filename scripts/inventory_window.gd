extends PanelContainer
class_name InventoryWindow

## The hero window (I or C). Tab "Снаряжение": the hero doll with nine
## equipment slots and her characteristics on the left, the bag as a grid of
## item cells on the right — drag an item onto a slot to wear it, drag a worn
## item back to the bag (or click it) to take it off. Tab "Навыки": active
## skills for the 1–4 bar and passives.

signal filter_selected(index: int)
signal sort_selected(index: int)
signal use_requested(item_id: String)
signal compare_requested(item_id: String)
signal compare_cleared
signal unequip_requested(slot: String)
signal craft_requested
signal assign_requested(slot_index: int, skill_id: String)
## A piece dropped on a particular slot (the second ring slot, say).
signal equip_to_requested(item_id: String, slot: String)
## The bag was rearranged by hand.
signal reordered
signal mark_changed(item_id: String, mark: String)

## Left of the hero: hands and rings; right: armour, cloak and jewellery.
const SLOT_POSITIONS := {"blade": Vector2(0, 0), "offhand": Vector2(0, 36), "ring1": Vector2(0, 92), "ring2": Vector2(0, 128),
	"armor": Vector2(172, 0), "cloak": Vector2(172, 32), "amulet": Vector2(172, 64), "earrings": Vector2(172, 96), "relic": Vector2(172, 128)}
const GRID_COLUMNS := 10
const HINT := "Перетащите вещь в ячейку снаряжения, чтобы надеть, или в сумку, чтобы снять. Наведите на предмет для сравнения."

var tab: String = "gear"
var tab_buttons: Dictionary = {}
var gear_page: HBoxContainer
var skills_view: SkillsPage
## «Отряд»: companions' level, skills, gear and tactics (owner's list №19).
var party_view: PartyPage
## Equipment drop targets around the hero.
var equipment_list: Control
var slot_buttons: Dictionary = {}
var stats_label: Label
var stats_grid: GridContainer
var item_list: GridContainer
var bag_area: BagDropArea
var filter_button: OptionButton
var sort_button: OptionButton
var detail: Label
var bag_caption: Label
var _gold: Label
var _level: Label
var _empty_bag: CenterContainer
var _empty_hint: Label
## Category tabs over the bag: all, equipment, consumables, resources.
var category_tabs: Array = []
const CATEGORIES := [["Всё", "ui/hud/bag.png"], ["Снаряжение", "icons/iron_sword.png"], ["Расходники", "icons/health_potion.png"], ["Ресурсы", "icons/wood.png"]]
const MIN_ROWS := 6
var _portrait: AtlasTexture
var _portrait_rect: TextureRect
var _frame := 0
var _clock := 0.0
var _player: PlayerCharacter
var _skills: CombatSkills
## The bag cells in the order shown (for drag reordering).
var _shown: Array[String] = []

func _reorder(item_id: String, before_id: String) -> void:
	if _player == null or item_id.is_empty() or item_id == before_id:
		return
	_player.move_in_bag(item_id, before_id, _shown)
	reordered.emit()

func _ready() -> void:
	position = Vector2(12, 12)
	custom_minimum_size = Vector2(616, 334)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiStyle.panel(false))
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", 4)
	add_child(contents)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	contents.add_child(top)
	var title := UiStyle.heading("Герой")
	title.custom_minimum_size = Vector2(70, 0)
	top.add_child(title)
	for entry in [["gear", "Снаряжение"], ["skills", "Навыки"], ["party", "Отряд"]]:
		var button := Button.new()
		button.text = entry[1]
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(92, 20)
		button.add_theme_font_size_override("font_size", UiFont.px(10))
		UiStyle.small_toggle(button)
		var tab_id: String = entry[0]
		button.pressed.connect(func() -> void: show_tab(tab_id))
		top.add_child(button)
		tab_buttons[tab_id] = button
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	top.add_child(UiStyle.icon("ui/hud/coins.png", 15))
	_gold = UiStyle.label("", 9, UiStyle.TITLE)
	_gold.custom_minimum_size.x = 40
	top.add_child(_gold)
	var craft := Button.new()
	craft.custom_minimum_size.x = 70
	craft.text = "Ремесло [B]"
	craft.add_theme_font_size_override("font_size", UiFont.px(9))
	craft.focus_mode = Control.FOCUS_NONE
	UiStyle.small_toggle(craft)
	craft.pressed.connect(func() -> void: craft_requested.emit())
	top.add_child(craft)
	top.add_child(UiStyle.label("  I / C — закрыть", 8, UiStyle.MUTED))
	_build_gear_page(contents)
	skills_view = SkillsPage.new()
	skills_view.visible = false
	skills_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	skills_view.assign_requested.connect(func(index: int, skill_id: String) -> void: assign_requested.emit(index, skill_id))
	skills_view.detail_changed.connect(func(text: String) -> void: detail.text = text)
	contents.add_child(skills_view)
	party_view = PartyPage.new()
	party_view.visible = false
	party_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	party_view.changed.connect(func() -> void:
		if _player != null:
			_player.stats_changed.emit())
	contents.add_child(party_view)
	detail = UiStyle.label("", 9, UiStyle.MUTED)
	detail.add_theme_stylebox_override("normal", UiStyle.inset(UiStyle.SLOT_BG, Color("32364b"), 2))
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail.max_lines_visible = 2
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size = Vector2(596, 26)
	detail.text = HINT
	contents.add_child(detail)
	visible = false

func _build_gear_page(contents: VBoxContainer) -> void:
	gear_page = HBoxContainer.new()
	gear_page.add_theme_constant_override("separation", 8)
	contents.add_child(gear_page)
	# Left: the doll and characteristics.
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(202, 0)
	left.add_theme_constant_override("separation", 4)
	gear_page.add_child(left)
	var doll := Control.new()
	doll.custom_minimum_size = Vector2(202, 158)
	left.add_child(doll)
	var stage := Panel.new()
	stage.position = Vector2(35, 0)
	stage.size = Vector2(132, 158)
	stage.add_theme_stylebox_override("panel", UiStyle.inset(UiStyle.SLOT_BG, UiStyle.GOLD, 1))
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	doll.add_child(stage)
	var sky := MenuTabs.landscape(Rect2(90, 145, 680, 620), 117)
	sky.position = Vector2(1, 1)
	sky.size = Vector2(130, 117)
	stage.add_child(sky)
	_portrait_rect = TextureRect.new()
	_portrait_rect.position = Vector2(49, 8)
	_portrait_rect.size = Vector2(104, 104)
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	doll.add_child(_portrait_rect)
	equipment_list = Control.new()
	equipment_list.size = doll.custom_minimum_size
	equipment_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	doll.add_child(equipment_list)
	stats_label = UiStyle.heading("", 14)
	stats_label.position = Vector2(0, 118)
	stats_label.size = Vector2(132, 21)
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_label.clip_text = true
	stage.add_child(stats_label)
	_level = UiStyle.label("", 9, UiStyle.TEAL)
	_level.position = Vector2(0, 141)
	_level.size.x = 132
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage.add_child(_level)
	var stats := PanelContainer.new()
	stats.add_theme_stylebox_override("panel", UiStyle.inset(UiStyle.SLOT_BG, Color("343a50"), 5))
	left.add_child(stats)
	stats_grid = GridContainer.new()
	stats_grid.columns = 4
	stats_grid.add_theme_constant_override("h_separation", 4)
	stats_grid.add_theme_constant_override("v_separation", 1)
	stats.add_child(stats_grid)
	# Right: the bag.
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 3)
	gear_page.add_child(right)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 4)
	right.add_child(controls)
	bag_caption = UiStyle.label("СУМКА", 9, UiStyle.TITLE)
	bag_caption.custom_minimum_size = Vector2(120, 0)
	bag_caption.clip_text = true
	controls.add_child(bag_caption)
	for index in CATEGORIES.size():
		var tab_button := Button.new()
		tab_button.toggle_mode = true
		tab_button.focus_mode = Control.FOCUS_NONE
		tab_button.custom_minimum_size = Vector2(34, 20)
		tab_button.tooltip_text = str(CATEGORIES[index][0])
		var icon_path := str(CATEGORIES[index][1])
		if ResourceLoader.exists("res://assets/" + icon_path):
			tab_button.icon = WorldArt.texture(icon_path)
		tab_button.expand_icon = false
		UiStyle.fit_icon(tab_button, 14)
		tab_button.add_theme_font_size_override("font_size", UiFont.px(8))
		tab_button.add_theme_constant_override("h_separation", 2)
		UiStyle.small_toggle(tab_button)
		var category_index: int = index
		tab_button.pressed.connect(func() -> void:
			filter_button.select(category_index)
			filter_selected.emit(category_index))
		controls.add_child(tab_button)
		category_tabs.append(tab_button)
	var grow := Control.new()
	grow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(grow)
	filter_button = OptionButton.new()
	filter_button.visible = false
	filter_button.add_theme_font_size_override("font_size", UiFont.px(9))
	filter_button.custom_minimum_size = Vector2(104, 18)
	filter_button.focus_mode = Control.FOCUS_NONE
	filter_button.add_item("Все предметы", 0)
	filter_button.add_item("Снаряжение", 1)
	filter_button.add_item("Расходники", 2)
	filter_button.add_item("Материалы", 3)
	filter_button.tooltip_text = "Фильтр содержимого сумки"
	filter_button.item_selected.connect(func(index: int) -> void: filter_selected.emit(index))
	controls.add_child(filter_button)
	sort_button = OptionButton.new()
	sort_button.custom_minimum_size = Vector2(76, 20)
	sort_button.add_theme_font_size_override("font_size", UiFont.px(9))
	sort_button.focus_mode = Control.FOCUS_NONE
	sort_button.add_item("Обычно", 0)
	sort_button.add_item("А–Я", 1)
	sort_button.add_item("Редкость", 2)
	sort_button.tooltip_text = "Порядок отображения предметов"
	sort_button.item_selected.connect(func(index: int) -> void: sort_selected.emit(index))
	controls.add_child(sort_button)
	var bag := Control.new()
	bag.custom_minimum_size.y = 231
	bag.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(bag)
	bag_area = BagDropArea.new()
	bag.add_child(bag_area)
	bag_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bag_area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bag_area.unequip_requested.connect(func(slot: String) -> void: unequip_requested.emit(slot))
	bag_area.reorder_requested.connect(_reorder)
	bag_area.add_theme_stylebox_override("panel", UiStyle.inset(UiStyle.SLOT_BG, Color("343a50"), 6))
	item_list = GridContainer.new()
	item_list.columns = GRID_COLUMNS
	item_list.add_theme_constant_override("h_separation", 3)
	item_list.add_theme_constant_override("v_separation", 3)
	bag_area.add_child(item_list)
	# Keep all empty squares as drop targets under this hint.
	_empty_bag = CenterContainer.new()
	_empty_bag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bag.add_child(_empty_bag)
	_empty_bag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var hint := VBoxContainer.new()
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_empty_bag.add_child(hint)
	var art := UiStyle.icon("world_hd/sky/linked_islets.png", 104)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	art.custom_minimum_size.y = 64
	hint.add_child(art)
	_empty_hint = UiStyle.heading("", 14)
	_empty_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_child(_empty_hint)
	hint.add_child(UiStyle.label("Сюда попадут ваши находки и награды", 9, UiStyle.MUTED))

func show_tab(tab_id: String) -> void:
	tab = tab_id
	for id in tab_buttons:
		(tab_buttons[id] as Button).button_pressed = id == tab
	gear_page.visible = tab == "gear"
	skills_view.visible = tab == "skills"
	party_view.visible = tab == "party"
	match tab:
		"gear":
			detail.text = HINT
		"skills":
			detail.text = "Дважды щёлкните по навыку, чтобы добавить его на панель. Чтобы убрать навык, перетащите его за пределы панели."
		"party":
			detail.text = "Спутники получают очки навыков с каждым уровнем. Снаряжение для них можно выбрать из сумки героя."
	if tab == "skills" and _player != null:
		skills_view.populate(_player, _skills)
	if tab == "party" and _skills != null:
		party_view.populate(_skills.game.crew)

## The front-facing idle frame of the hero's sheet (8 rows of facings).
func _portrait_region(frame: int) -> Rect2:
	var sheet := _portrait.atlas
	if sheet == null:
		return Rect2(16, 12, 32, 32)
	var cell := sheet.get_height() / 8
	var frames := maxi(1, sheet.get_width() / cell)
	var x := cell * (frame % frames)
	if cell > 64:
		return Rect2(x + cell * 0.2, cell * 0.2, cell * 0.6, cell * 0.68)
	return Rect2(x + 16, 12, 32, 32)

func set_skills(skills: CombatSkills) -> void:
	_skills = skills

func _process(delta: float) -> void:
	if not visible or _portrait == null:
		return
	_clock += delta
	if _clock >= 0.16:
		_clock = 0.0
		_frame += 1
		_portrait.region = _portrait_region(_frame)

func populate(player: PlayerCharacter, filter_index: int, sort_index: int, preferred_order: Array, fallback_names: Dictionary, fallback_descriptions: Dictionary, rarity_names: Dictionary, consumable_ids: Array) -> void:
	_player = player
	for id in tab_buttons:
		(tab_buttons[id] as Button).button_pressed = id == tab
	if tab == "skills":
		skills_view.populate(player, _skills)
	if tab == "party" and _skills != null:
		party_view.populate(_skills.game.crew)
	_populate_doll(player)
	for child in item_list.get_children():
		item_list.remove_child(child)
		child.queue_free()
	var available_item_ids: Array[String] = []
	for item_id in preferred_order:
		if int(player.inventory.get(item_id, 0)) > 0:
			available_item_ids.append(item_id)
	var additional_item_ids: Array[String] = []
	for key in player.inventory.keys():
		var item_id: String = str(key)
		if not preferred_order.has(item_id) and int(player.inventory.get(item_id, 0)) > 0:
			additional_item_ids.append(item_id)
	additional_item_ids.sort()
	available_item_ids.append_array(additional_item_ids)
	var item_ids: Array[String] = []
	var counts := [available_item_ids.size(), 0, 0, 0]
	for item_id in available_item_ids:
		counts[{"equipment": 1, "consumable": 2}.get(InventoryItemOrder.category(player, item_id, consumable_ids), 3)] += 1
	for index in category_tabs.size():
		var tab_button: Button = category_tabs[index]
		tab_button.button_pressed = index == filter_index
		tab_button.text = str(counts[index])
	for item_id in available_item_ids:
		var category_name: String = InventoryItemOrder.category(player, item_id, consumable_ids)
		if filter_index == 1 and category_name != "equipment":
			continue
		if filter_index == 2 and category_name != "consumable":
			continue
		if filter_index == 3 and category_name != "other":
			continue
		item_ids.append(item_id)
	InventoryItemOrder.sort_items(player, item_ids, sort_index, fallback_names)
	if sort_index == 0:
		# "Обычно": gear first, then consumables, then resources — or the
		# player's own order once the bag was rearranged (new items go last).
		var rank := {"equipment": 0, "consumable": 1, "other": 2}
		var grouped: Array[String] = []
		for wanted in [0, 1, 2]:
			for item_id in item_ids:
				if int(rank.get(InventoryItemOrder.category(player, item_id, consumable_ids), 2)) == wanted:
					grouped.append(item_id)
		item_ids = grouped
		if not player.bag_order.is_empty():
			var placed: Array[String] = []
			for id in player.bag_order:
				if item_ids.has(str(id)):
					placed.append(str(id))
			for id in item_ids:
				if not placed.has(id):
					placed.append(id)
			item_ids = placed
	_shown = item_ids.duplicate()
	_empty_bag.visible = item_ids.is_empty()
	_empty_hint.text = "Сумка пуста" if available_item_ids.is_empty() else "В этой категории пока пусто"
	item_list.modulate.a = 0.2 if item_ids.is_empty() else 1.0
	bag_caption.text = "СУМКА · %s" % str(CATEGORIES[clampi(filter_index, 0, CATEGORIES.size() - 1)][0]).to_upper()
	if item_ids.is_empty():
		bag_caption.text += "  — пусто" if available_item_ids.is_empty() else ""
	for item_id in item_ids:
		var button := InventoryItemButton.new()
		button.configure(player, item_id, fallback_names, fallback_descriptions, rarity_names, consumable_ids)
		button.use_requested.connect(func(requested_id: String) -> void: use_requested.emit(requested_id))
		# The item card (tooltip) now shows the comparison itself.
		button.unequip_requested.connect(func(slot: String) -> void: unequip_requested.emit(slot))
		button.reorder_requested.connect(_reorder)
		button.mark_requested.connect(func(marked_id: String) -> void:
			var mark := player.cycle_item_mark(marked_id)
			mark_changed.emit(marked_id, mark))
		var line := button.summary
		var hints := button.tooltip_text.split("\n")
		var hint: String = hints[mini(hints.size() - 1, 1)] if hints.size() > 1 else hints[0]
		button.hovered.connect(func(_id: String) -> void: detail.text = line + "   ·   " + hint)
		button.unhovered.connect(func() -> void:
			detail.text = HINT
			compare_cleared.emit())
		item_list.add_child(button)
	# Empty cells make the bag read as a bag.
	var shown := item_list.get_child_count()
	var cells := maxi(MIN_ROWS * GRID_COLUMNS, int(ceil(float(shown) / GRID_COLUMNS)) * GRID_COLUMNS)
	for index in cells - shown:
		item_list.add_child(EmptyBagCell.new())

func _populate_doll(player: PlayerCharacter) -> void:
	for child in equipment_list.get_children():
		equipment_list.remove_child(child)
		child.queue_free()
	slot_buttons.clear()
	for slot in PlayerCharacter.SLOTS:
		var button := EquipSlot.new()
		button.setup(player, slot)
		button.position = SLOT_POSITIONS[slot]
		button.equip_requested.connect(func(item_id: String, target: String) -> void: equip_to_requested.emit(item_id, target))
		button.unequip_requested.connect(func(s: String) -> void: unequip_requested.emit(s))
		button.mouse_exited.connect(func() -> void: detail.text = HINT)
		button.hovered.connect(func(s: String) -> void:
			var worn := str(player.equipment.get(s, ""))
			var empty_line := "занята: двуручное оружие держат обеими руками" if s == "offhand" and player.two_handed() else "пусто — перетащите сюда подходящий предмет из сумки"
			detail.text = "%s: %s" % [EquipSlot.NAMES[s], (player.get_item_name(worn) + "   ·   клик или перетащите в сумку — снять") if not worn.is_empty() else empty_line])
		equipment_list.add_child(button)
		slot_buttons[slot] = button
	var sheet := WorldArt.texture("sprites/chibi/%s/idle.png" % player._chibi_id())
	if sheet != null:
		if _portrait == null:
			_portrait = AtlasTexture.new()
		_portrait.atlas = sheet
		_portrait.region = _portrait_region(_frame)
		_portrait_rect.texture = _portrait
	stats_label.text = player.hero_name
	stats_label.add_theme_font_size_override("font_size", 11 if player.hero_name.length() > 10 else 14)
	_level.text = "Уровень %d" % player.level
	_gold.text = str(player.gold)
	for child in stats_grid.get_children():
		stats_grid.remove_child(child)
		child.queue_free()
	var regen := player._equipped_stat("hp_regen")
	var lines := [
		["Здоровье", "%d/%d" % [player.health, player.max_health]], ["Мана", "%d/%d" % [player.mana, player.max_mana]],
		["Физ. урон", "%d · %s" % [player.get_melee_damage() if not player.has_bow() else player.get_ranged_damage(), str(SkywardGame.WEAPON_PROFILES.get(player.weapon_kind(), {}).get("name", "Меч")).to_lower()]],
		["Маг. урон", "+%d%%" % roundi((player.get_spell_power_multiplier() - 1.0) * 100.0)],
		["Крит", "%d%%" % roundi(player.get_crit_chance() * 100.0)], ["Крит. урон", "×%.1f" % player.get_crit_multiplier()],
		["Броня", str(player.get_armor())], ["Маг. защ.", str(player.get_resist())],
		["Блок", ("%d%%" % roundi(player.get_block() * 100.0)) if player.has_shield() else "нет щита"], ["Реген", ("+%d/5с" % regen) if regen > 0 else "—"],
		["Ловкость", str(player.get_stat("agility"))], ["Воля", str(player.get_stat("will"))],
		["Сила маг.", str(player.get_stat("power"))], ["Опыт", "%d/%d" % [player.experience, player.experience_to_next]],
	]
	for line in lines:
		var name_label := UiStyle.label(line[0], 7, UiStyle.MUTED)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats_grid.add_child(name_label)
		var tint: Color = {"Здоровье": Color("ff9c99"), "Мана": Color("88caff"), "Опыт": UiStyle.TEAL}.get(line[0], UiStyle.TEXT)
		var value_label := UiStyle.label(line[1], 9, tint)
		value_label.custom_minimum_size = Vector2(42, 0)
		if stats_grid.get_child_count() % 4 == 1:
			var gutter := StyleBoxEmpty.new()
			gutter.content_margin_right = 5
			value_label.add_theme_stylebox_override("normal", gutter)
			value_label.custom_minimum_size.x += 5
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_label.clip_text = true
		value_label.mouse_filter = Control.MOUSE_FILTER_PASS
		value_label.tooltip_text = "%s — %s" % line
		stats_grid.add_child(value_label)
	# Old callers read the compact line too.
	stats_label.tooltip_text = "Сила магии %d (+%d%% урона) · Воля %d · Ловкость %d · Броня %d" % [
		player.get_stat("power"), roundi((player.get_spell_power_multiplier() - 1.0) * 100.0),
		player.get_stat("will"), player.get_stat("agility"), player.get_armor()]
