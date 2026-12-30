extends PanelContainer
class_name DefeatPanel

signal restart_requested
signal load_requested
signal menu_requested

const Trim := preload("res://scripts/hud_trim.gd")

var hint_label: Label
var load_button: Button

func _ready() -> void:
	position = Vector2(150, 66)
	custom_minimum_size = Vector2(340, 228)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiStyle.panel(true))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	add_child(box)
	var title := UiStyle.heading("Путешествие прервано", 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var description := Trim.label("Герой пал в бою. Но это ещё не конец истории.", 12, UiStyle.TEXT)
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(description)
	hint_label = Trim.label("Выберите, как продолжить.", 11, UiStyle.MUTED)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint_label)
	_button(box, "Начать заново", func() -> void: restart_requested.emit())
	load_button = _button(box, "Загрузить сохранение", func() -> void: load_requested.emit())
	_button(box, "Главное меню", func() -> void: menu_requested.emit())
	visible = false

func _button(parent: VBoxContainer, value: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = value
	UiStyle.small_toggle(button)
	button.custom_minimum_size.y = 25
	button.add_theme_font_override("font", Trim.FONT)
	button.add_theme_font_size_override("font_size", 13)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func show_defeat(can_load: bool) -> void:
	load_button.disabled = not can_load
	hint_label.text = "Сохранение найдено. Можно вернуться к последней записи." if can_load else "Сохранений пока нет. Начните новое приключение."
	visible = true
