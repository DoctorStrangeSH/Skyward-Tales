extends CanvasLayer
class_name ScreenGrade

## The colour pass over the world (stage 21): cool shadows, warm lights,
## a soft vignette — assets/shaders/screen_grade.gdshader. Sits between the
## world and the interface (the HUD is layer 2). Off in the settings →
## `GameSettings` key "color_grade".

var rect: ColorRect
var _material: ShaderMaterial
var _drift := Vector2.ZERO
static var _noise: Texture2D

func _ready() -> void:
	layer = 1
	add_to_group("screen_grade")
	rect = ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material = ShaderMaterial.new()
	_material.shader = load("res://assets/shaders/screen_grade.gdshader")
	if _noise == null:
		var noise := FastNoiseLite.new()
		noise.seed = 19036
		noise.frequency = 0.032
		noise.fractal_octaves = 3
		_noise = ImageTexture.create_from_image(noise.get_seamless_image(256, 256))
	_material.set_shader_parameter("clouds", _noise)
	rect.material = _material
	add_child(rect)
	apply()

func apply() -> void:
	rect.visible = GameSettings.get_bool("color_grade")
	set_process(rect.visible)

func _process(delta: float) -> void:
	var game := get_parent() as SkywardGame
	if game == null or game.day_night == null:
		return
	var sun := 0.0
	if not game.is_indoors() and game.current_region != "storm_isle":
		if game.day_night.cycles_here():
			sun = smoothstep(0.45, 0.93, game.day_night.canvas.color.g)
		elif RegionCatalog.style(game.current_region) == "haven":
			sun = 1.0
	_material.set_shader_parameter("sun", sun)
	if sun <= 0.0:
		return
	# Sample the drifting cloud bank in world space even while zooming.
	var camera := get_viewport().get_canvas_transform().affine_inverse()
	var size := get_viewport().get_visible_rect().size * camera.get_scale()
	_drift += Vector2(4.0, 1.25) * delta
	_material.set_shader_parameter("world_start", camera.origin - _drift)
	_material.set_shader_parameter("world_size", size)
