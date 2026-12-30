extends PanelContainer
class_name WorldMapPanel

signal travel_requested(region_id: String)

var map_view: WorldMinimap
var quest_label: Label
var travel_row: HFlowContainer
var title_label: Label
var _region_title: String = ""
var overview: WorldOverview
var region_canvas: Control
var tab_region: Button
var tab_world: Button

const Trim := preload("res://scripts/hud_trim.gd")
const MAP_SIZE := Vector2(596, 258)

func _ready() -> void:
	position = Vector2(14, 6)
	custom_minimum_size = Vector2(612, 348)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel", UiStyle.panel(false))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	title_label = UiStyle.heading("Карта региона", 15)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	tab_region = _tab("Регион", false)
	tab_world = _tab("Мир", true)
	header.add_child(tab_region)
	header.add_child(tab_world)
	box.add_child(header)
	var canvas := Control.new()
	canvas.custom_minimum_size = MAP_SIZE
	box.add_child(canvas)
	region_canvas = canvas
	overview = WorldOverview.new()
	overview.custom_minimum_size = MAP_SIZE
	overview.process_mode = Node.PROCESS_MODE_ALWAYS
	overview.travel_requested.connect(func(region_id: String) -> void: travel_requested.emit(region_id))
	overview.visible = false
	box.add_child(overview)
	box.move_child(overview, canvas.get_index() + 1)
	map_view = preload("res://scripts/world_minimap.gd").new() as WorldMinimap
	map_view.follow = false
	map_view.position = Vector2(0, 0)
	map_view.size = MAP_SIZE - Vector2(0, 15)
	map_view.custom_minimum_size = map_view.size
	canvas.add_child(map_view)
	canvas.add_child(_legend())
	quest_label = _label("Задание: исследуйте мир.", 10, Color(0.83, 0.89, 0.91))
	quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_label.max_lines_visible = 2
	box.add_child(quest_label)
	# Travel lives on the world tab now (click an island with ◆); the row
	# keeps one button per stone for keyboard-free tests and old callers.
	travel_row = HFlowContainer.new()
	travel_row.visible = false
	box.add_child(travel_row)
	visible = false

## Small key to the map icons in the corner.
func _legend() -> Control:
	var legend := Label.new()
	legend.text = "◆  Цель задания      !  Взять задание      ?  Сдать задание      ◆  Камень неба      □  Выход      •  Враг"
	legend.custom_minimum_size.x = MAP_SIZE.x
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legend.add_theme_font_size_override("font_size", UiFont.px(8))
	legend.add_theme_color_override("font_color", Color("b8cedf"))
	legend.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	legend.add_theme_constant_override("outline_size", 3)
	legend.position = Vector2(0, MAP_SIZE.y - 13)
	legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return legend

## Awakened sky stones: the world tab marks them with ◆ and travels on click.
func set_destinations(current: String, destinations: Array[String]) -> void:
	overview.awake = destinations.duplicate()
	overview.current = current
	for child in travel_row.get_children():
		travel_row.remove_child(child)
		child.queue_free()
	if destinations.is_empty():
		travel_row.add_child(_label("Пробуждайте небесные камни, чтобы перемещаться между землями.", 9, Color(0.62, 0.7, 0.78)))
		return
	travel_row.add_child(_label("Переместиться:", 9, Color(0.75, 0.88, 1.0)))
	for region_id in destinations:
		var button := Button.new()
		button.text = "%s · ур. %d" % [RegionCatalog.display_name(region_id), RegionCatalog.level(region_id)]
		button.add_theme_font_size_override("font_size", UiFont.px(9))
		button.disabled = region_id == current
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(func() -> void: travel_requested.emit(region_id))
		UiStyle.style_button(button)
		travel_row.add_child(button)

func _tab(text: String, world: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.x = 65
	button.add_theme_font_size_override("font_size", UiFont.px(9))
	UiStyle.style_button(button)
	UiStyle.small_toggle(button)
	button.add_theme_stylebox_override("disabled", UiStyle.relief("selected", 1))
	button.add_theme_color_override("font_disabled_color", UiStyle.TITLE)
	button.add_theme_font_override("font", Trim.FONT)
	button.add_theme_font_size_override("font_size", 12)
	button.pressed.connect(func() -> void: show_world(world))
	return button

## Switches between this land's map and the whole world.
func show_world(world: bool) -> void:
	overview.visible = world
	region_canvas.visible = not world
	title_label.text = "Карта мира" if world else _region_title
	tab_world.disabled = world
	tab_region.disabled = not world

func set_world(current_region: String, visited_regions: Dictionary, awake_regions: Array = [], badges: Dictionary = {}, route: Array = []) -> void:
	overview.set_world(current_region, visited_regions, awake_regions if not awake_regions.is_empty() else overview.awake, badges, route)

func _label(value: String, font_size: int, color: Color) -> Label:
	return Trim.label(value, font_size + 1, color)

func show_region(region: String, hero: Vector2, landmarks: Dictionary, quest: String) -> void:
	map_view.update_map(region, hero, landmarks)
	_region_title = "%s · ур. %d" % [RegionCatalog.display_name(region), RegionCatalog.level(region)]
	show_world(false)
	quest_label.text = "ЗАДАНИЕ: " + quest
	quest_label.tooltip_text = quest
	visible = true
