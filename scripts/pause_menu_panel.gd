extends PanelContainer
class_name PauseMenuPanel

## Pause menu with three pages: main actions, controls and settings.

signal resume_requested
signal save_requested
signal load_requested
signal menu_requested

const Trim := preload("res://scripts/hud_trim.gd")
const CONTROLS := [
	["WASD / стрелки", "движение"],
	["ЛКМ", "удар или выстрел. Отпустите на золоте для +25%"],
	["ПКМ", "выстрел, импульс посоха или заклинание"],
	["Колесо мыши", "сменить заклинание"],
	["1 – 4", "навыки на панели"],
	["Shift (держать)", "бег"],
	["Пробел", "рывок (неуязвимость)"],
	["F", "блок, при точном нажатии — парирование и контратака"],
	["G", "совместный приём со спутником"],
	["E", "говорить, подбирать, открывать"],
	["Q / R", "зелье здоровья / маны"],
	["Tab", "меню игры (последняя вкладка)"],
	["I / C", "герой: снаряжение, навыки, отряд"],
	["J / M / T / K", "журнал / карта / таланты и путь / бестиарий"],
	["L", "занятия мира"],
	["N", "календарь: праздники, ярмарки, дни рождения"],
	["B", "ремесло (Enter — создать)"],
	["F6 / F9", "быстрое сохранение / загрузка"],
	["Esc", "закрыть окно / пауза"],
]

var main_page: VBoxContainer
var controls_page: VBoxContainer
var settings_page: VBoxContainer
var hints_toggle: CheckButton
var damage_toggle: CheckButton
var shake_toggle: CheckButton
var music_slider: HSlider
var sfx_slider: HSlider
var resolution_picker: OptionButton
var window_picker: OptionButton
var settings: SettingsPanel

func _ready() -> void:
	custom_minimum_size = Vector2(248, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiStyle.panel(true, 14))
	# Main page stays the first child (tests and HUD rely on it).
	main_page = _page("Пауза", true)
	_button(main_page, "Продолжить", func() -> void: resume_requested.emit(), true)
	_button(main_page, "Сохранить", func() -> void: save_requested.emit())
	_button(main_page, "Загрузить", func() -> void: load_requested.emit())
	_button(main_page, "Главное меню", func() -> void: menu_requested.emit())
	_button(main_page, "Управление", func() -> void: show_page(controls_page))
	_button(main_page, "Настройки", func() -> void: show_page(settings_page))

	controls_page = _page("Управление")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 2)
	for row in CONTROLS:
		var key := Trim.label(row[0], 10, UiStyle.TEAL)
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.custom_minimum_size.x = 94
		key.add_theme_stylebox_override("normal", UiStyle.inset(UiStyle.SLOT_BG, UiStyle.SLOT_EDGE, 0))
		grid.add_child(key)
		grid.add_child(Trim.label(row[1], 10, UiStyle.TEXT))
	controls_page.add_child(grid)
	_button(controls_page, "Назад", func() -> void: show_page(main_page))

	settings_page = _page("Настройки")
	settings = SettingsPanel.new()
	settings_page.add_child(settings)
	hints_toggle = settings.hints_toggle
	damage_toggle = settings.damage_toggle
	shake_toggle = settings.shake_toggle
	music_slider = settings.music_slider
	sfx_slider = settings.sfx_slider
	resolution_picker = settings.resolution_picker
	window_picker = settings.window_picker
	_button(settings_page, "Назад", func() -> void: show_page(main_page))
	# A sibling of the pages, behind the panel itself. It follows page size
	# changes without participating in the container's minimum size.
	var shade := Node2D.new()
	shade.show_behind_parent = true
	shade.draw.connect(func() -> void: shade.draw_rect(get_viewport_rect(), Color("170d13b0")))
	add_child(shade)
	var center := func() -> void:
		position = ((get_viewport_rect().size - size) / 2.0).round()
		shade.position = -position
		shade.queue_redraw()
	resized.connect(center)
	get_viewport().size_changed.connect(center)
	show_page(main_page)
	visible = false

func show_page(page: VBoxContainer) -> void:
	for child in [main_page, controls_page, settings_page]:
		child.visible = child == page
	reset_size()

func _page(title: String, illustrated: bool = false) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var label := UiStyle.heading(title, 18 if illustrated else 16)
	if illustrated:
		var banner := MenuTabs.landscape(Rect2(0, 0, 1672, 490), 66, Color("d7d6e5"))
		Trim.mount(banner)
		banner.add_child(label)
		label.position = Vector2(14, 20)
		box.add_child(banner)
	else:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(label)
	add_child(box)
	return box

func _button(parent: VBoxContainer, title: String, callback: Callable, primary: bool = false) -> void:
	var button := Button.new()
	button.text = title
	UiStyle.small_toggle(button)
	button.custom_minimum_size.y = 25 if primary else 20
	if primary:
		button.add_theme_stylebox_override("normal", UiStyle.relief("selected", 1))
		button.add_theme_color_override("font_color", Color("fff2c7"))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", Trim.FONT)
	button.add_theme_font_size_override("font_size", 14 if primary else 12)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.pressed.connect(callback)
	parent.add_child(button)
