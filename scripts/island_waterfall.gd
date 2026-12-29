@tool
extends Node2D
class_name IslandWaterfall

## Editable continuous water. Preview this scene in Godot; the same instance
## is used by the game. Grain keeps its world scale when the stream is widened.
const ATLAS := "res://assets/world_hd/cliffs/waterfall.png"
const FLOW := preload("res://assets/shaders/island_waterfall.gdshader")
const INLET := preload("res://assets/shaders/lake_outlet.gdshader")

@export_group("Размер потока")
@export_range(8.0, 384.0, 1.0) var stream_width: float = 64.0:
	set(value):
		stream_width = clampf(value, 8.0, 384.0)
		_request_refresh()
@export_range(64.0, 1024.0, 1.0) var drop_length: float = 240.0:
	set(value):
		drop_length = clampf(value, 64.0, 1024.0)
		_request_refresh()
## Zero for a spring in the rock. Set a length to join an upstream lake.
@export_range(0.0, 512.0, 1.0) var inlet_length: float = 0.0:
	set(value):
		inlet_length = clampf(value, 0.0, 512.0)
		_request_refresh()
@export_group("Вода")
@export_range(0.0, 4.0, 0.05) var flow_speed: float = 1.0:
	set(value):
		flow_speed = clampf(value, 0.0, 4.0)
		_request_refresh()
@export var water_tint: Color = Color(0.90, 0.98, 1.0, 1.0):
	set(value):
		water_tint = value
		_request_refresh()
@export_range(0.0, 0.8, 0.01) var cloud_fade: float = 0.28:
	set(value):
		cloud_fade = clampf(value, 0.0, 0.8)
		_request_refresh()
@export var show_lip: bool = true:
	set(value):
		show_lip = value
		_request_refresh()
@export_group("Предпросмотр")
@export var animate_in_editor: bool = false:
	set(value):
		animate_in_editor = value
		_request_refresh()

var stream: ColorRect
var flow_material: ShaderMaterial
var inlet: ColorRect
var inlet_material: ShaderMaterial
var left_cap: Sprite2D
var right_cap: Sprite2D
var clock: float = 0.0

## Legacy/data-driven outlets still use this; scene instances use the exports.
func setup(width: float, length: float, phase: float = 0.0, speed: float = 1.0) -> void:
	stream_width = width
	drop_length = length
	flow_speed = speed
	clock = fposmod(phase, 120.0)
	if stream != null:
		_refresh()

func _ready() -> void:
	if not ResourceLoader.exists(ATLAS):
		return
	stream = get_node_or_null("Flow") as ColorRect
	if stream == null:
		stream = ColorRect.new()
		stream.name = "Flow"
		stream.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(stream)
	flow_material = ShaderMaterial.new()
	flow_material.shader = FLOW
	flow_material.set_shader_parameter("atlas", load(ATLAS))
	stream.material = flow_material
	left_cap = _cap("res://assets/world_hd/props/waterfall_lip_left.png", "LeftBank")
	right_cap = _cap("res://assets/world_hd/props/waterfall_lip_right.png", "RightBank")
	_refresh()

func _cap(path: String, child_name: String) -> Sprite2D:
	if not ResourceLoader.exists(path):
		return null
	var cap := get_node_or_null(NodePath(child_name)) as Sprite2D
	if cap == null:
		cap = Sprite2D.new()
		cap.name = child_name
		add_child(cap)
	cap.texture = load(path)
	cap.scale = Vector2.ONE * 0.5
	cap.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	cap.z_index = 1
	return cap

func _request_refresh() -> void:
	if is_inside_tree():
		_refresh.call_deferred()

func _refresh() -> void:
	if stream == null or flow_material == null:
		return
	stream.position = Vector2(-stream_width * 0.5, 0.0)
	stream.size = Vector2(stream_width, drop_length)
	if is_instance_valid(left_cap):
		left_cap.position = Vector2(-stream_width * 0.5 - 3.0, -2.0)
		left_cap.visible = show_lip
	if is_instance_valid(right_cap):
		right_cap.position = Vector2(stream_width * 0.5 + 3.0, -2.0)
		right_cap.visible = show_lip
	flow_material.set_shader_parameter("stream_width", stream_width)
	flow_material.set_shader_parameter("drop_length", drop_length)
	flow_material.set_shader_parameter("water_tint", water_tint)
	flow_material.set_shader_parameter("cloud_fade", cloud_fade)
	flow_material.set_shader_parameter("clock", clock)
	_refresh_inlet()
	set_process(not Engine.is_editor_hint() or animate_in_editor)

func _refresh_inlet() -> void:
	if inlet_length <= 0.0:
		if inlet != null:
			inlet.hide()
		return
	if inlet == null:
		inlet = ColorRect.new()
		inlet.name = "Shallows"
		inlet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inlet_material = ShaderMaterial.new()
		inlet_material.shader = INLET
		inlet.material = inlet_material
		add_child(inlet)
		for art in BANKS:
			var detail := Sprite2D.new()
			detail.texture = load("res://assets/world_hd/%s.png" % art[0])
			detail.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			detail.scale = Vector2.ONE * float(art[3])
			detail.flip_h = float(art[1]) > 0.0
			inlet.add_child(detail)
	inlet.show()
	inlet.size = Vector2(stream_width * 1.8 + 16.0, inlet_length)
	inlet.position = Vector2(-inlet.size.x * 0.5, -inlet_length)
	inlet_material.set_shader_parameter("extent", inlet.size)
	inlet_material.set_shader_parameter("stream_width", stream_width)
	inlet_material.set_shader_parameter("water_tint", water_tint)
	inlet_material.set_shader_parameter("clock", clock)
	for index in BANKS.size():
		var detail := inlet.get_child(index) as Sprite2D
		var art: Array = BANKS[index]
		detail.position = Vector2(inlet.size.x * 0.5 + stream_width * float(art[1]), inlet_length * float(art[2]))
		detail.visible = show_lip and inlet_length >= 90.0 and stream_width >= 32.0

## Offsets in stream widths from the centre, distance downstream and scale.
## Low stones mark the ford that can be crossed on foot.
const BANKS := [
	["props/waterfall_lip_right", -0.69, 0.11, 0.8],
	["greenreach/wild_fern", -0.85, 0.12, 0.5],
	["greenreach/blue_rock_flowers", 0.77, 0.10, 0.62],
	["greenreach/grassy_lip_b", 0.74, 0.17, 0.47],
	["greenreach/grassy_lip_a", -0.33, 0.25, 0.4],
	["props/waterfall_lip_left", 0.57, 0.31, 0.59],
	["greenreach/daisy_tuft", 0.67, 0.34, 0.58],
	["greenreach/flat_stones", -0.20, 0.46, 0.49],
	["greenreach/stepping_stones", 0.05, 0.45, 0.5],
	["greenreach/flat_stones", 0.32, 0.44, 0.52],
	["props/waterfall_lip_right", -0.43, 0.51, 0.5],
	["greenreach/wild_fern", -0.64, 0.62, 0.52],
	["greenreach/grassy_lip_b", -0.62, 0.66, 0.4],
	["greenreach/blue_rock_flowers", 0.34, 0.72, 0.5],
	["greenreach/lupines", -0.72, 0.86, 0.53],
	["props/waterfall_lip_left", -0.53, 0.89, 0.55],
	["greenreach/grassy_lip_a", 0.55, 0.86, 0.43],
]

func _process(delta: float) -> void:
	if flow_material == null:
		return
	# 120 is a common period of the atlas and flow phases, at every speed.
	clock = fposmod(clock + delta * flow_speed, 120.0)
	flow_material.set_shader_parameter("clock", clock)
	if inlet_length > 0.0 and inlet_material != null:
		inlet_material.set_shader_parameter("clock", clock)
