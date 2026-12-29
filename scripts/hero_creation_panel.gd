extends PanelContainer
class_name HeroCreationPanel

signal confirmed(hero_name: String, gender: String)
signal cancelled

const Faces := preload("res://scripts/face_atlas.gd")
const CARD_SIZE := Vector2(188, 106)
const PORTRAIT_SIZE := 96.0
const IDLE_STEP := 1.0 / 6.0

var gender := "m"
var difficulty_picker: OptionButton
var name_edit: LineEdit
var male_button: Button
var female_button: Button
var _name_touched := false
var _cards: Dictionary = {}
var _frame_clock := 0.0
var _frame := 0

func _ready() -> void:
	add_theme_stylebox_override("panel", UiStyle.panel(true, 19))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var title := UiStyle.heading("Кто отправится в путь?", 20)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var row := _row(box)
	male_button = _card(row, "Юноша", "m")
	female_button = _card(row, "Девушка", "f")
	var fields := _row(box)
	var name_column := _field(fields, "Имя героя")
	name_edit = LineEdit.new()
	name_edit.max_length = 14
	name_edit.custom_minimum_size.y = 23
	name_edit.select_all_on_focus = true
	name_edit.focus_entered.connect(func() -> void:
		if not _name_touched:
			name_edit.select_all.call_deferred())
	name_edit.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and not event.pressed and not _name_touched:
			name_edit.select_all.call_deferred())
	name_edit.placeholder_text = "Введите имя"
	name_edit.text_changed.connect(func(_t: String) -> void: _name_touched = true)
	name_column.add_child(name_edit)
	var difficulty := _field(fields, "Сложность")
	difficulty_picker = OptionButton.new()
	difficulty_picker.custom_minimum_size.y = 23
	for level_name in Difficulty.names():
		difficulty_picker.add_item(str(level_name))
	difficulty_picker.select(Difficulty.default_level())
	difficulty.add_child(difficulty_picker)
	var level_text := UiStyle.label(str(Difficulty.info(difficulty_picker.selected)["text"]), 9, UiStyle.MUTED)
	level_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	level_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_text.custom_minimum_size = Vector2(CARD_SIZE.x * 2 + 10, 28)
	box.add_child(level_text)
	difficulty_picker.item_selected.connect(func(index: int) -> void:
		level_text.text = str(Difficulty.info(index)["text"])
		GameSettings.set_float("difficulty", float(index)))
	var actions := _row(box)
	var back := Button.new()
	back.text = "Назад"
	back.custom_minimum_size.x = 94
	back.pressed.connect(func() -> void: cancelled.emit())
	actions.add_child(back)
	var start := Button.new()
	start.text = "Начать приключение"
	start.custom_minimum_size = Vector2(0, 27)
	start.size_flags_horizontal = SIZE_EXPAND_FILL
	start.add_theme_stylebox_override("normal", UiStyle.inset(Color("19434c"), UiStyle.GOLD, 2))
	start.add_theme_font_override("font", UiStyle.DISPLAY_FONT)
	start.add_theme_font_size_override("font_size", 14)
	start.add_theme_color_override("font_color", UiStyle.TITLE)
	start.pressed.connect(confirm)
	actions.add_child(start)
	select_gender(gender)

func _row(parent: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	return row

func _field(parent: HBoxContainer, caption: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = CARD_SIZE.x
	column.add_theme_constant_override("separation", 3)
	column.add_child(UiStyle.label(caption, 9, UiStyle.TITLE))
	parent.add_child(column)
	return column

func _card(parent: HBoxContainer, label: String, value: String) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.custom_minimum_size = CARD_SIZE
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.pressed.connect(select_gender.bind(value))
	parent.add_child(button)
	var id := "hero_" + value
	var face := UiStyle.icon("", int(PORTRAIT_SIZE))
	face.texture = Faces.get_face(id)
	face.texture_filter = TEXTURE_FILTER_LINEAR
	face.size = Vector2.ONE * PORTRAIT_SIZE
	face.position = Vector2(5, 5)
	button.add_child(face)

	# Source sheets have eight directions, one per row. Keep the entire cell
	# around the feet so the idle animation never crops hair or neighbours.
	var idle := AtlasTexture.new()
	idle.atlas = WorldArt.texture("sprites/chibi/%s/idle.png" % id)
	var cell := idle.atlas.get_height() / 8.0
	idle.region = Rect2(0, 0, cell, cell)
	idle.filter_clip = true
	var sprite := UiStyle.icon("", 0)
	sprite.texture = idle
	sprite.size = Vector2(94, 94)
	sprite.position = Vector2(97, -6)
	button.add_child(sprite)
	var caption := UiStyle.heading(label, 13)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.position = Vector2(101, 79)
	caption.size = Vector2(86, 20)
	button.add_child(caption)
	_cards[value] = idle
	return button

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_frame_clock += delta
	if _frame_clock < IDLE_STEP:
		return
	_frame_clock = fmod(_frame_clock, IDLE_STEP)
	var atlas: AtlasTexture = _cards[gender]
	var stride := atlas.region.size.x
	_frame = (_frame + 1) % roundi(atlas.atlas.get_width() / stride)
	atlas.region.position.x = stride * _frame

func select_gender(value: String) -> void:
	gender = "f" if value == "f" else "m"
	_style_card(male_button, gender == "m")
	_style_card(female_button, gender == "f")
	if not _name_touched or name_edit.text.strip_edges().is_empty():
		name_edit.text = StoryText.DEFAULT_NAMES[gender]
		_name_touched = false
	_frame = 0
	for card in _cards.values():
		(card as AtlasTexture).region.position.x = 0

func _style_card(button: Button, chosen: bool) -> void:
	button.button_pressed = chosen
	var style := UiStyle.inset(Color("17364b") if chosen else UiStyle.SLOT_BG, UiStyle.TITLE if chosen else UiStyle.SLOT_EDGE)
	style.set_border_width_all(2 if chosen else 1)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var variant := style.duplicate() as StyleBoxFlat
		if state.begins_with("hover"):
			variant.bg_color = Color("23405a")
			variant.border_color = UiStyle.TITLE
		button.add_theme_stylebox_override(state, variant)
	button.modulate = Color.WHITE if chosen else Color("b0b4c4")

func hero_data() -> Dictionary:
	var hero_name := name_edit.text.strip_edges()
	if hero_name.is_empty():
		hero_name = StoryText.DEFAULT_NAMES[gender]
	return {"name": hero_name, "gender": gender}

func confirm() -> void:
	var data := hero_data()
	confirmed.emit(data["name"], data["gender"])
