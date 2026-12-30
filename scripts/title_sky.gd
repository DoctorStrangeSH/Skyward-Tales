extends TextureRect

## The painted landscape stays still. Short blue streaks trace the falling
## water, while two independent layers of fireflies drift up from the grass.
const FALLS := [Vector4(0.517, 0.409, 0.658, 0.009), Vector4(0.629, 0.465, 0.717, 0.007), Vector4(0.757, 0.405, 0.585, 0.005)]
var _time := 0.0
var _sparks: Array[Vector4] = []
var _glow: GradientTexture2D

func _ready() -> void:
	texture = preload("res://assets/ui/skyward_dusk.png")
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Keep the hero and the castle in proportion on a tall display.
	# Resize this whole illustration so the waterfall particles and
	# glints keep their positions relative to the painted landmarks.
	get_viewport().size_changed.connect(_cover)
	_cover()
	_glow = GradientTexture2D.new()
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.gradient = Gradient.new()
	_glow.gradient.offsets = PackedFloat32Array([0.0, 0.24, 1.0])
	_glow.gradient.colors = PackedColorArray([Color("fffbc4"), Color("ffd96370"), Color("ff9c4000")])
	var rng := RandomNumberGenerator.new()
	rng.seed = 57239
	for i in 58:
		_sparks.append(Vector4(rng.randf(), rng.randf(), rng.randf_range(0.6, 1.6), rng.randf() * TAU))

func _cover() -> void:
	var visible_size := get_viewport_rect().size
	var ratio := visible_size / texture.get_size()
	size = (texture.get_size() * maxf(ratio.x, ratio.y)).ceil()
	position = ((visible_size - size) * Vector2(0.67, 0.50)).round()

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	for fall in FALLS:
		for i in 14:
			var phase := fposmod(_time * (0.65 + float(i % 4) * 0.15) + i * 0.618, 1.0)
			var pos := Vector2(fall.x + sin(i * 2.4) * fall.w, lerpf(fall.y, fall.z, phase)) * size
			draw_rect(Rect2(pos, Vector2(0.5, 1 + i % 4)), Color(0.87, 0.98, 1.0, sin(phase * PI) * 0.7))
	for s in _sparks:
		var phase := fposmod(s.y + _time * s.z * 0.048, 1.0)
		var pulse := (0.7 + 0.3 * sin(_time * 2.0 + s.w)) * sin(phase * PI)
		var p := Vector2(s.x * size.x + sin(_time * s.z + s.w) * 7.0, size.y * (1.01 - s.x * 0.12 - phase * 0.25))
		var radius := 3.2 * s.z
		draw_texture_rect(_glow, Rect2(p - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, Color(1, 1, 1, pulse))
		draw_rect(Rect2(p, Vector2.ONE * s.z * 0.75), Color(1, 0.97, 0.65, pulse))
	for i in 18:
		var s := _sparks[i]
		var point := Vector2(s.x * 0.55, s.y * 0.22) * size
		var strength := pow(maxf(0.0, sin(_time * s.z + s.w)), 5.0)
		var star := Color(0.8, 0.96, 1.0, strength * 0.9)
		draw_line(point - Vector2.RIGHT * 1.3, point + Vector2.RIGHT * 1.3, star, 0.45, true)
		draw_line(point - Vector2.DOWN * 2.0, point + Vector2.DOWN * 2.0, star, 0.45, true)
