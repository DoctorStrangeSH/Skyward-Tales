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
signal close_requested
signal talents_requested
signal assign_requested(slot_index: int, skill_id: String)
## A piece dropped on a particular slot (the second ring slot, say).
signal equip_to_requested(item_id: String, slot: String)
## The bag was rearranged by hand.
signal reordered
signal mark_changed(item_id: String, mark: String)

## Left of the hero: hands and rings; right: armour, cloak and jewellery.
const Calling := preload("res://scripts/calling.gd")
const Trim := preload("res://scripts/hud_trim.gd")
const SLOT_POSITIONS := {"blade": Vector2(0, 0), "offhand": Vector2(0, 43), "ring1": Vector2(0, 85), "ring2": Vector2(0, 128),
	"armor": Vector2(172, 0), "cloak": Vector2(172, 32), "amulet": Vector2(172, 64), "earrings": Vector2(172, 96), "relic": Vector2(172, 128)}
const GRID_COLUMNS := 10
const HINT := "Наведите на предмет для сравнения   ·   Щелчок — надеть или снять   ·   Средняя кнопка — пометить"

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
var _empty_tip: Label
var favorites: Button
## Category tabs over the bag: all, equipment, consumables, resources.
var category_tabs: Array = []
const CATEGORIES := [["Всё", "ui/hud/bag.png"], ["Снаряжение", "icons/iron_sword.png"], ["Расходники", "icons/health_potion.png"], ["Ресурсы", "icons/wood.png"]]
const MIN_ROWS := 6
var _portrait: AtlasTexture
var _portrait_rect: TextureRect
var _sprite: DirectionalSprite
var _swap: Button
var _player: PlayerCharacter
var _skills: CombatSkills
## The bag cells in the order shown (for drag reordering).
var _shown: Array[String] = []

func _reorder(item_id: String, before_id: String) -> void:
	if _player == null or item_id.is_empty() or item_id == before_id:
		return
	_player.move_in_bag(item_id, before_id, _shown)
	reordered.emit()

func _draw() -> void:
	Trim.frame(self, Rect2(Vector2.ZERO, size))

func _ready() -> void:
	position = Vector2(12, 12)
	custom_minimum_size = Vector2(616, 334)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var frame := StyleBoxEmpty.new()
	frame.set_content_margin_all(9)
	add_theme_stylebox_override("panel", frame)
	var backdrop := MenuTabs.landscape(Rect2(10, 0, 1650, 930), 0, Color(0.58, 0.75, 1, 0.22))
	add_child(backdrop)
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
		button.add_theme_font_override("font", Trim.FONT)
		button.add_theme_font_size_override("font_size", 12)
		UiStyle.small_toggle(button)
		var tab_id: String = entry[0]
		button.pressed.connect(func() -> void: show_tab(tab_id))
		top.add_child(button)
		tab_buttons[tab_id] = button
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	top.add_child(UiStyle.icon("ui/hud/coins.png", 15))
	_gold = Trim.label("", 11, UiStyle.TITLE)
	_gold.custom_minimum_size.x = 40
	top.add_child(_gold)
	var craft := Button.new()
	craft.custom_minimum_size.x = 70
	craft.text = "Ремесло [B]"
	craft.add_theme_font_override("font", Trim.FONT)
	craft.add_theme_font_size_override("font_size", 11)
	craft.focus_mode = Control.FOCUS_NONE
	UiStyle.small_toggle(craft)
	craft.pressed.connect(func() -> void: craft_requested.emit())
	top.add_child(craft)
	var close := Button.new()
	close.custom_minimum_size.x = 67
	close.text = "Закрыть"
	close.tooltip_text = "Закрыть окно героя  [I / C]"
	close.focus_mode = Control.FOCUS_NONE
	close.add_theme_font_override("font", Trim.FONT)
	close.add_theme_font_size_override("font_size", 11)
	UiStyle.small_toggle(close)
	close.pressed.connect(func() -> void: close_requested.emit())
	top.add_child(close)
	_build_gear_page(contents)
	skills_view = SkillsPage.new()
	skills_view.visible = false
	skills_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	skills_view.talents_requested.connect(func() -> void: talents_requested.emit())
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
	detail = Trim.label("", 11, UiStyle.MUTED)
	detail.add_theme_stylebox_override("normal", UiStyle.inset(Color("261923e0"), Color("745542"), 1))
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
	_portrait_rect.position = Vector2(1, 1)
	_portrait_rect.size = Vector2(130, 117)
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_portrait_rect)
	var trim := Control.new()
	trim.size = Vector2(132, 119)
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(trim)
	Trim.mount(trim)
	# Toggle between the illustrated calling and the animated field sprite.
	_swap = Button.new()
	_swap.toggle_mode = true
	_swap.focus_mode = Control.FOCUS_NONE
	_swap.position = Vector2(97, 7)
	_swap.size = Vector2(28, 28)
	_swap.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_swap.expand_icon = true
	_sprite = DirectionalSprite.new()
	_sprite.visibility_changed.connect(func() -> void: _sprite.set_process(_sprite.is_visible_in_tree()))
	_swap.add_child(_sprite)
	_swap.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_swap.toggled.connect(func(_value: bool) -> void: _update_preview())
	UiStyle.small_toggle(_swap)
	stage.add_child(_swap)
	equipment_list = Control.new()
	equipment_list.size = doll.custom_minimum_size
	equipment_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	doll.add_child(equipment_list)
	stats_label = UiStyle.heading("", 14)
	stats_label.position = Vector2(0, 118)
	stats_label.size = Vector2(132, 21)
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_label.clip_text = true
	stats_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stats_label.mouse_filter = Control.MOUSE_FILTER_PASS
	stage.add_child(stats_label)
	_level = Trim.label("", 11, UiStyle.TEAL)
	_level.position = Vector2(0, 139)
	_level.size.x = 132
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage.add_child(_level)
	var stats := PanelContainer.new()
	stats.add_theme_stylebox_override("panel", UiStyle.inset(UiStyle.SLOT_BG, UiStyle.SLOT_EDGE, 5))
	left.add_child(stats)
	stats_grid = GridContainer.new()
	stats_grid.columns = 4
	stats_grid.add_theme_constant_override("h_separation", 4)
	stats_grid.add_theme_constant_override("v_separation", 1)
	stats.add_child(stats_grid)
	stats.draw.connect(func() -> void:
		var center := Vector2(stats.size.x * 0.5, stats.size.y * 0.5)
		var dy := Vector2(0, center.y - 6)
		stats.draw_line(center - dy, center + dy, Color("87584990"), 0.5)
		Trim.jewel(stats, center, 2.2))
	# Right: the bag.
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 3)
	gear_page.add_child(right)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 4)
	right.add_child(controls)
	bag_caption = Trim.label("Сумка", 12, UiStyle.TITLE)
	bag_caption.custom_minimum_size = Vector2(108, 0)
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
		tab_button.add_theme_font_override("font", Trim.FONT)
		tab_button.add_theme_font_size_override("font_size", 11)
		tab_button.add_theme_constant_override("h_separation", 2)
		UiStyle.small_toggle(tab_button)
		var category_index: int = index
		tab_button.pressed.connect(func() -> void:
			filter_button.select(category_index)
			filter_selected.emit(category_index))
		controls.add_child(tab_button)
		category_tabs.append(tab_button)
	favorites = Button.new()
	favorites.toggle_mode = true
	favorites.focus_mode = Control.FOCUS_NONE
	favorites.custom_minimum_size = Vector2(21, 20)
	favorites.tooltip_text = "Только избранное · средняя кнопка мыши ставит метку"
	favorites.icon = Trim.art("experience")
	favorites.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.fit_icon(favorites, 15)
	UiStyle.small_toggle(favorites)
	favorites.toggled.connect(func(_on: bool) -> void: filter_selected.emit(filter_button.selected))
	controls.add_child(favorites)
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
	sort_button.add_theme_font_override("font", Trim.FONT)
	sort_button.add_theme_font_size_override("font_size", 11)
	UiStyle.small_toggle(sort_button)
	for state in ["normal", "hover", "pressed"]:
		var style := sort_button.get_theme_stylebox(state)
		style.content_margin_left = 5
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
	var lining := MenuTabs.landscape(Rect2(0, 0, 1672, 941), 0, Color("efcc9a9b"))
	bag.add_child(lining)
	lining.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bag_area = BagDropArea.new()
	bag.add_child(bag_area)
	bag_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bag_area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bag_area.unequip_requested.connect(func(slot: String) -> void: unequip_requested.emit(slot))
	bag_area.reorder_requested.connect(_reorder)
	bag_area.add_theme_stylebox_override("panel", UiStyle.inset(Color("24141c92"), UiStyle.SLOT_EDGE, 6))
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
	_empty_tip = Trim.label("", 11, UiStyle.MUTED)
	_empty_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_child(_empty_tip)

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

func _update_preview() -> void:
	var animated := _swap.button_pressed and not _sprite.chibi_id.is_empty()
	_portrait_rect.texture = _portrait
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_portrait_rect.visible = not animated
	_swap.icon = _portrait if animated else null
	_swap.tooltip_text = "Портрет призвания" if animated else "Показать героя в полный рост"
	_swap.visible = not _sprite.chibi_id.is_empty()
	# The same idle animation and equipment as in the world. The sprite
	# uses its feet as the pivot, with the toggle as its local origin.
	_sprite.position = Vector2(-33, 96) if animated else Vector2(13, 23)
	_sprite.scale = Vector2.ONE * (1.1 if animated else 0.255)

func set_skills(skills: CombatSkills) -> void:
	_skills = skills

func populate(player: PlayerCharacter, filter_index: int, sort_index: int, preferred_order: Array, fallback_names: Dictionary, fallback_descriptions: Dictionary, rarity_names: Dictionary, consumable_ids: Array) -> void:
	_player = player
	filter_button.select(filter_index)
	sort_button.select(sort_index)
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
	if favorites.button_pressed:
		available_item_ids = available_item_ids.filter(func(id: String) -> bool: return player.item_mark(id) == "fav")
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
	_empty_tip.text = "Сюда попадут ваши находки и награды"
	if favorites.button_pressed:
		_empty_hint.text = "В избранном пока пусто" if available_item_ids.is_empty() else "Здесь нет избранных предметов"
		_empty_tip.text = "Нажмите колёсико мыши на предмете, чтобы добавить его в избранное"
	item_list.modulate.a = 0.2 if item_ids.is_empty() else 1.0
	bag_caption.text = "Избранное" if favorites.button_pressed else "Сумка · %s" % str(CATEGORIES[clampi(filter_index, 0, CATEGORIES.size() - 1)][0])
	if item_ids.is_empty() and not favorites.button_pressed:
		bag_caption.text = "Сумка · пусто"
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
	_portrait = Calling.portrait(player.calling, player.hero_gender)
	if _sprite.chibi_id != player._chibi_id():
		_sprite.configure_chibi(player._chibi_id())
	_sprite.set_calling(player.calling)
	if _sprite.attire != null:
		_sprite.attire.show_equipment(player)
		_sprite.attire.showcase = true
	_update_preview()
	stats_label.text = player.hero_name
	stats_label.add_theme_font_size_override("font_size", 11 if player.hero_name.length() > 10 else 14)
	_level.text = "%s  ·  ур. %d" % [Calling.title(player.calling), player.level]
	_gold.text = str(player.gold)
	for child in stats_grid.get_children():
		stats_grid.remove_child(child)
		child.queue_free()
	var regen := player._equipped_stat("hp_regen")
	var lines := [
		["Здоровье", "%d/%d" % [player.health, player.max_health]], ["Мана", "%d/%d" % [player.mana, player.max_mana]],
		[str(SkywardGame.WEAPON_PROFILES.get(player.weapon_kind(), {}).get("name", "Оружие")), str(player.get_ranged_damage() if player.has_bow() else player.get_melee_damage())],
		["Маг. урон", "+%d%%" % roundi((player.get_spell_power_multiplier() - 1.0) * 100.0)],
		["Крит", "%d%%" % roundi(player.get_crit_chance() * 100.0)], ["Крит. урон", ("×%.1f" % player.get_crit_multiplier()).replace(".", ",")],
		["Броня", str(player.get_armor())], ["Маг. защ.", str(player.get_resist())],
		["Блок", ("%d%%" % roundi(player.get_block() * 100.0)) if player.has_shield() else "нет щита"], ["Реген", ("+%d/5с" % regen) if regen > 0 else "—"],
		["Ловкость", str(player.get_stat("agility"))], ["Воля", str(player.get_stat("will"))],
		["Сила маг.", str(player.get_stat("power"))], ["Опыт", "%d/%d" % [player.experience, player.experience_to_next]],
	]
	for line in lines:
		var name_label := Trim.label(line[0], 10, UiStyle.MUTED)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats_grid.add_child(name_label)
		var tint: Color = {"Здоровье": Color("ff9c99"), "Мана": Color("88caff"), "Опыт": UiStyle.TEAL}.get(line[0], UiStyle.TEXT)
		var value_label := Trim.label(line[1], 10, tint)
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
		if stats_grid.get_child_count() == 5:
			value_label.tooltip_text = "Физический урон · %s — %s" % line
		stats_grid.add_child(value_label)
	# Old callers read the compact line too.
	stats_label.tooltip_text = "%s  ·  %s\nСила магии %d (+%d%% урона) · Воля %d · Ловкость %d · Броня %d" % [
		player.hero_name, Calling.title(player.calling),
		player.get_stat("power"), roundi((player.get_spell_power_multiplier() - 1.0) * 100.0),
		player.get_stat("will"), player.get_stat("agility"), player.get_armor()]
