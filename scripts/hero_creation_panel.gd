extends PanelContainer
class_name HeroCreationPanel

signal confirmed(hero_name: String, gender: String)
signal cancelled

const Calling := preload("res://scripts/calling.gd")
const Tableau := preload("res://scripts/hero_tableau.gd")
const Trim := preload("res://scripts/hud_trim.gd")
const CARD_SIZE := Vector2(164, 146)

var gender := "m"
var calling := "blade"
var difficulty_picker: OptionButton
var name_edit: LineEdit
var male_button: Button
var female_button: Button
var preview := DirectionalSprite.new()
var _name_touched := false
var _cards := {}
var _portraits := {}
var _technique: Label
var _hint: Label
var _canvas := Control.new()

func _ready() -> void:
	add_theme_stylebox_override("panel", UiStyle.panel(true, 17))
	_canvas.custom_minimum_size = Vector2(512, 305)
	_canvas.draw.connect(_ornaments)
	add_child(_canvas)
	var title := UiStyle.heading("Выберите призвание", 20)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(title, 0, -3, 512, 26)
	for id in Calling.IDS:
		_card(id)
	_canvas.add_child(preview)
	preview.position = Vector2(30, 222)
	_technique = Trim.label("", 14, UiStyle.TITLE)
	_hint = Trim.label("", 12, UiStyle.MUTED)
	_place(_technique, 57, 183, 452, 19)
	_place(_hint, 57, 202, 452, 17)
	_place(Trim.label("Имя", 12, UiStyle.GOLD), 0, 236, 27, 16)
	_create_name_field()
	male_button = _gender_button("Герой", "m", 180)
	female_button = _gender_button("Героиня", "f", 243)
	_place(Trim.label("Сложность", 12, UiStyle.GOLD), 322, 236, 65, 16)
	difficulty_picker = OptionButton.new()
	for level_name in Difficulty.names():
		difficulty_picker.add_item(str(level_name))
	difficulty_picker.select(Difficulty.default_level())
	difficulty_picker.add_theme_font_size_override("font_size", 12)
	_place(difficulty_picker, 384, 232, 128, 24)
	var level_text := Trim.label(str(Difficulty.info(difficulty_picker.selected)["text"]), 10, UiStyle.MUTED)
	level_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(level_text, 0, 257, 512, 16)
	difficulty_picker.item_selected.connect(func(index: int) -> void:
		level_text.text = str(Difficulty.info(index)["text"])
		GameSettings.set_float("difficulty", float(index)))
	var back := Button.new()
	back.text = "Назад"
	back.pressed.connect(func() -> void: cancelled.emit())
	_place(back, 0, 277, 126, 28)
	var start := Button.new()
	start.text = "Начать приключение"
	start.add_theme_stylebox_override("normal", UiStyle.inset(Color("733c28"), UiStyle.GOLD, 2))
	start.add_theme_stylebox_override("hover", UiStyle.inset(Color("95572f"), UiStyle.TITLE, 2))
	start.add_theme_font_override("font", UiStyle.DISPLAY_FONT)
	start.add_theme_font_size_override("font_size", 15)
	start.add_theme_color_override("font_color", UiStyle.TITLE)
	start.pressed.connect(confirm)
	_place(start, 135, 277, 377, 28)
	select_gender(gender)

func _place(control: Control, x: int, y: int, w: int, h: int) -> void:
	control.position = Vector2(x, y)
	control.size = Vector2(w, h)
	if (control is Button or control is LineEdit) and not control.has_theme_font_override("font"):
		control.add_theme_font_override("font", Trim.FONT)
		control.add_theme_font_size_override("font_size", 12)
	_canvas.add_child(control)

func _ornaments() -> void:
	for x in [0, 371]:
		_canvas.draw_line(Vector2(x, 12), Vector2(x + 141, 12), Color("a17749"))
		Trim.jewel(_canvas, Vector2(x + (141 if x == 0 else 0), 12), 3)
	_canvas.draw_line(Vector2(0, 226), Vector2(512, 226), Color("a17749"))
	Trim.jewel(_canvas, Vector2(256, 226), 3)

func _create_name_field() -> void:
	name_edit = LineEdit.new()
	name_edit.max_length = 14
	name_edit.select_all_on_focus = true
	name_edit.focus_entered.connect(func() -> void:
		if not _name_touched:
			name_edit.select_all.call_deferred())
	name_edit.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and not event.pressed and not _name_touched:
			name_edit.select_all.call_deferred())
	name_edit.placeholder_text = "Введите имя"
	name_edit.text_changed.connect(func(_t: String) -> void: _name_touched = true)
	_place(name_edit, 30, 232, 140, 24)

func _gender_button(title: String, value: String, x: int) -> Button:
	var button := Button.new()
	button.text = title
	button.toggle_mode = true
	button.add_theme_font_size_override("font_size", 12)
	UiStyle.small_toggle(button)
	button.pressed.connect(select_gender.bind(value))
	_place(button, x, 232, 62, 24)
	return button

func _card(id: String) -> void:
	var path: Dictionary = Calling.PATHS[id]
	var card := Button.new()
	_cards[id] = card
	card.toggle_mode = true
	card.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	card.pressed.connect(select_calling.bind(id))
	_place(card, Calling.IDS.find(id) * 174, 30, int(CARD_SIZE.x), int(CARD_SIZE.y))
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var edge := UiStyle.TITLE if "pressed" in state else UiStyle.SLOT_EDGE
		if state in ["focus", "hover"]:
			edge = UiStyle.TEAL
		var frame := UiStyle.inset(Color("22131a"), edge, 0)
		frame.set_border_width_all(2 if "pressed" in state else 1)
		card.add_theme_stylebox_override(state, frame)
	var stage := Control.new()
	stage.mouse_filter = MOUSE_FILTER_IGNORE
	stage.size = CARD_SIZE - Vector2(6, 6)
	stage.position = Vector2(3, 3)
	stage.clip_contents = true
	card.add_child(stage)
	var portrait := Tableau.new()
	_portraits[id] = portrait
	stage.add_child(portrait)
	stage.visibility_changed.connect(func() -> void:
		portrait.process_mode = PROCESS_MODE_INHERIT if stage.is_visible_in_tree() else PROCESS_MODE_DISABLED)
	var veil := Control.new()
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	veil.draw.connect(func() -> void:
		var shade := PackedVector2Array([Vector2(3, 81), Vector2(161, 81), Vector2(161, 128), Vector2(3, 128)])
		var deep := Color("24141bfa")
		var clear := Color("24141b00")
		veil.draw_polygon(shade, PackedColorArray([clear, clear, deep, deep]))
		veil.draw_rect(Rect2(3, 128, 158, 15), deep)
		if card.button_pressed:
			Trim.jewel(veil, Vector2(CARD_SIZE.x / 2, 1), 5))
	card.add_child(veil)
	var name_label := UiStyle.heading(path.title, 17)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.size = Vector2(164, 22)
	name_label.position = Vector2(0, 103)
	card.add_child(name_label)
	var equipment := Trim.label(path.equipment, 11, path.color)
	equipment.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	equipment.size = Vector2(164, 15)
	equipment.position = Vector2(0, 125)
	card.add_child(equipment)
	card.toggled.connect(func(_on: bool) -> void: veil.queue_redraw())

func select_gender(value: String) -> void:
	gender = "f" if value == "f" else "m"
	male_button.button_pressed = gender == "m"
	female_button.button_pressed = gender == "f"
	if not _name_touched or name_edit.text.strip_edges().is_empty():
		name_edit.text = StoryText.DEFAULT_NAMES[gender]
		_name_touched = false
	for id in Calling.IDS:
		_portraits[id].setup(id, gender)
	preview.configure_chibi("hero_" + gender, 10.0, 1.12)
	preview.set_direction_vector(Vector2.DOWN)
	select_calling(calling)

func select_calling(id: String) -> void:
	calling = Calling.valid_id(id)
	for key in _cards:
		_cards[key].button_pressed = key == calling
		_portraits[key].modulate = Color.WHITE if key == calling else Color("dbd6d5")
	preview.set_calling(calling)
	var path: Dictionary = Calling.PATHS[calling]
	_technique.text = "[1]   %s    ·    %s" % [path.technique, path.action]
	_technique.add_theme_color_override("font_color", path.color)
	_hint.text = path.hint

func hero_data() -> Dictionary:
	var hero_name := name_edit.text.strip_edges()
	if hero_name.is_empty():
		hero_name = StoryText.DEFAULT_NAMES[gender]
	return {"name": hero_name, "gender": gender}

func confirm() -> void:
	var data := hero_data()
	confirmed.emit(data["name"], data["gender"])
