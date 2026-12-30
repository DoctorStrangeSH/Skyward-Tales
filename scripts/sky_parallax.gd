extends Node2D
class_name SkyParallax

## Far islands and clouds in the sky around a floating land (stage 21,
## art: the owner's sky_harbor/parallax set in assets/world_hd/sky). They
## sit in the band of sky the camera can see past the rim and shift a
## little with the camera — the farther, the less — so the sky has depth;
## clouds also drift with the wind. Placement is fixed per land.

const DIR := "res://assets/world_hd/sky/"
const ISLANDS := ["castle_island", "windmill_island", "linked_islets", "floating_islet", "waterfall_island"]
const CLOUDS := ["cloud_bank", "cloud_tower", "cloud_wisp"]
## Lands whose sky is not a clear day sky get clouds only, tinted.
const TINTS := {"marsh": Color(0.8, 0.82, 0.78), "ash": Color(0.5, 0.42, 0.4), "rift": Color(0.7, 0.6, 0.9), "night": Color(0.46, 0.57, 0.94)}
const NO_ISLANDS := ["marsh", "ash", "rift"]

var items: Array = []
var _size := Vector2.ZERO
var bridge_corridors: Array[Rect2] = []
var _clock := 0.0
var _open_sky := false
var _wide_view := false

func setup(map_size: Vector2, region_id: String, style: String, gates: Array = []) -> void:
	for child in get_children():
		child.queue_free()
	items.clear()
	bridge_corridors.clear()
	for gate in gates:
		var point: Array = gate.get("position", [0, 0])
		var p := Vector2(float(point[0]), float(point[1]))
		var distances := [p.x, map_size.x - p.x, p.y, map_size.y - p.y]
		var edge := distances.find(distances.min())
		if float(distances[edge]) > 120.0:
			continue
		match edge:
			0: bridge_corridors.append(Rect2(-480, p.y - 64, 600, 128))
			1: bridge_corridors.append(Rect2(map_size.x - 120, p.y - 64, 600, 128))
			2: bridge_corridors.append(Rect2(p.x - 64, -480, 128, 600))
			3: bridge_corridors.append(Rect2(p.x - 64, map_size.y - 120, 128, 600))
	_size = map_size
	_clock = 0.0
	_open_sky = CliffRim.has_shores(region_id)
	_wide_view = _open_sky and region_id == "greenreach"
	z_index = -109
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("sky:" + region_id)
	var tint: Color = TINTS.get(style, Color.WHITE)
	if _open_sky:
		_sky_gradient(style == "night")
	if _wide_view:
		_island_sky(rng)
		return
	# Islands: beside and above the land (the cliffs hang below it).
	if style not in NO_ISLANDS:
		# One island per stretch of rim, so every edge of the land has a
		# neighbour in view somewhere.
		var spots: Array = []
		var rows := maxi(1, int(map_size.y / 420.0))
		for r in rows:
			var y := (r + rng.randf_range(0.3, 0.7)) / rows * map_size.y
			spots.append(Vector2(-rng.randf_range(58, 92), y))
			spots.append(Vector2(map_size.x + rng.randf_range(58, 92), (r + rng.randf_range(0.3, 0.7)) / rows * map_size.y))
		var cols := maxi(1, int(map_size.x / 520.0))
		for c in cols:
			spots.append(Vector2((c + rng.randf_range(0.3, 0.7)) / cols * map_size.x, -rng.randf_range(54, 84)))
		for i in spots.size():
			_add(str(ISLANDS[(i + rng.randi()) % ISLANDS.size()]), spots[i], rng.randf_range(0.2, 0.28), rng.randf_range(0.08, 0.18), 0.0, tint.lerp(Color(0.78, 0.88, 1.0), 0.28), 1)
	# Clouds along the narrower edges of the Grove and the Haven.
	if _open_sky:
		for i in ceili(map_size.y / 206.0):
			for edge_x in [-156.0, map_size.x + 156.0]:
				var pos := Vector2(edge_x, i * 206 + rng.randf_range(20.0, 130.0))
				_add("cloud_bank", pos, rng.randf_range(0.45, 0.67), 0.1, 0, tint)
		for i in ceili(map_size.x / 274.0):
			var pos := Vector2(i * 274, rng.randf_range(-139.0, -31.0))
			_add("foreground_cloud_bank", pos, 0.38, 0.07, 0, tint)
	# Clouds all around, lower ones under the land's foot.
	for i in 12:
		var edge := rng.randi() % 4
		var at := Vector2.ZERO
		match edge:
			0: at = Vector2(-rng.randf_range(30, 130), rng.randf() * map_size.y)
			1: at = Vector2(map_size.x + rng.randf_range(30, 130), rng.randf() * map_size.y)
			2: at = Vector2(rng.randf() * map_size.x, -rng.randf_range(30, 120))
			3: at = Vector2(rng.randf() * map_size.x, map_size.y + rng.randf_range(100, 140))
		_add(str(CLOUDS[rng.randi() % CLOUDS.size()]), at, rng.randf_range(0.22, 0.4), rng.randf_range(0.05, 0.3), rng.randf_range(1.5, 5.0), Color(tint.r, tint.g, tint.b, rng.randf_range(0.7, 0.95)))

func _sky_gradient(night: bool) -> void:
	# All four sides use the same sky, even when the camera sees two at once.
	var sky := Sprite2D.new()
	sky.name = "SkyBlue"
	var texture := GradientTexture2D.new()
	texture.width = 4
	texture.height = 256
	texture.fill_to = Vector2(0, 1)
	texture.gradient = Gradient.new()
	texture.gradient.set_color(0, Color("131b52") if night else Color("4096dc"))
	texture.gradient.set_color(1, Color("424d99") if night else Color("9ad4f7"))
	texture.gradient.add_point(0.45, Color("213782") if night else Color("51a9e3"))
	sky.texture = texture
	if not night:
		sky.texture = preload("res://assets/world_hd/sky/high_clouds.png")
		var sea := ShaderMaterial.new()
		sea.shader = preload("res://assets/shaders/cloud_sea.gdshader")
		sky.material = sea
	sky.position = _size * 0.5
	sky.scale = (_size + Vector2(960, 640)) / sky.texture.get_size()
	sky.z_index = -1
	add_child(sky)
	if night:
		var stars := CPUParticles2D.new()
		stars.name = "Starlight"
		stars.position = _size * 0.5
		stars.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		stars.emission_rect_extents = stars.position + Vector2(158, 158)
		stars.amount = 420
		stars.lifetime = 7.0
		stars.preprocess = stars.lifetime
		stars.gravity = Vector2.ZERO
		stars.scale_amount_min = 0.6
		stars.scale_amount_max = 1.35
		var twinkle := Gradient.new()
		twinkle.set_color(0, Color(1, 1, 1, 0))
		twinkle.add_point(0.4, Color(1, 0.94, 0.8, 0.92))
		twinkle.set_color(2, Color(0.7, 0.8, 1.0, 0))
		stars.color_ramp = twinkle
		add_child(stars)

func _island_sky(rng: RandomNumberGenerator) -> void:
	# The western gate looks out onto the high keep and a lower windmill.
	# More distant islands move less against the camera and fade into haze.
	var haze := Color(1.05, 1.06, 1.09, 0.96)
	_add("castle_island", Vector2(-142, 480), 0.295, 0.15, 0, Color(0.81, 0.92, 1.2, 0.74), 2)
	_add("linked_islets", Vector2(-180, 130), 0.48, 0.13, 0, Color.WHITE, 2)
	_add("floating_islet", Vector2(-340, 257), 0.17, 0.23, 0, haze, 1)
	_add("linked_islets", Vector2(-174, 747), 0.47, 0.16, 0, Color(0.82, 0.91, 1.21, 0.64), 2)
	_add("windmill_island", Vector2(-147, 797), 0.19, 0.12, 0, Color(0.78, 0.91, 1.22, 0.64), 2)
	_add("linked_islets", Vector2(-291, 979), 0.35, 0.22, 0, haze, 1)
	_add("waterfall_island", Vector2(-235, 1132), 0.39, 0.14, 0, Color.WHITE, 2)
	_add("floating_islet", Vector2(_size.x + 185, 113), 0.32, 0.24, 0, haze, 1)
	_add("windmill_island", Vector2(_size.x + 213, 287), 0.42, 0.15, 0, Color.WHITE, 2)
	_add("linked_islets", Vector2(_size.x + 200, 651), 0.52, 0.14, 0, Color.WHITE, 2)
	_add("castle_island", Vector2(_size.x + 241, 988), 0.36, 0.18, 0, haze, 2)
	_add("floating_islet", Vector2(_size.x + 147, 1114), 0.19, 0.21, 0, haze, 1)
	for i in 6:
		var at := Vector2(122 + i * 331, rng.randf_range(-139, -109))
		_add(ISLANDS[i % ISLANDS.size()], at, rng.randf_range(0.27, 0.36), 0.18, 0, haze, 2)
	# The broad banks stay on the horizon. Narrower clouds move below them.
	for side in [-1, 1]:
		var edge_x := 0.0 if side < 0 else _size.x
		for i in 8:
			var y := (i - 0.47) * 204.0
			var far := Vector2(edge_x + side * rng.randf_range(185, 390), y)
			_add("foreground_cloud_bank", far, rng.randf_range(0.42, 0.59), 0.22, 0, Color(1, 1, 1, 0.26))
			var near := Vector2(edge_x + side * rng.randf_range(70, 288), y + 88)
			_add(CLOUDS[i % 3], near, rng.randf_range(0.34, 0.58), 0.06, 0, Color(1, 1, 1, 0.32), 0)
	for i in 9:
		var x := i * 277.0 - 120.0
		_add("cloud_bank", Vector2(x, -43), rng.randf_range(0.59, 0.89), 0.10, 0, Color.WHITE, 0)
		_add("foreground_cloud_bank", Vector2(x, _size.y + rng.randf_range(119, 190)), 0.63, 0.08, 0, Color.WHITE, 3)
		_add("cloud_tower", Vector2(x + 78, _size.y + 143), rng.randf_range(0.52, 0.78), 0.11, 0, Color.WHITE, 0)
	_add("passenger_airship", Vector2(505, -89), 0.125, 0.08, -12, Color(0.9, 0.95, 1.0, 0.95), 3)
	var birds := Node2D.new()
	birds.name = "Swifts"
	birds.set_script(preload("res://scripts/sky_swifts.gd"))
	birds.set("size", _size)
	birds.z_index = 4
	add_child(birds)

func _add(art: String, at: Vector2, size: float, depth: float, drift: float, tint: Color, z: int = 0) -> void:
	var path := DIR + art + ".png"
	if not ResourceLoader.exists(path):
		return
	var sprite := Sprite2D.new()
	sprite.texture = load(path)
	sprite.scale = Vector2.ONE * size
	sprite.modulate = tint
	sprite.position = at
	sprite.z_index = z
	add_child(sprite)
	items.append({"node": sprite, "base": at, "depth": depth, "drift": drift, "island": art in ISLANDS})

## Work in world-space sprite bounds, after parallax. A distant island must
## never cover a near bridge or slide onto the walkable terrain.
func projected_position(item: Dictionary, view: Vector2) -> Vector2:
	var base: Vector2 = item["base"]
	var at := base + (view - base) * float(item["depth"])
	if not bool(item.get("island", false)):
		if _open_sky and is_zero_approx(item["drift"]):
			var phase := base.y * 0.033 + base.x * 0.071
			at.x += sin(_clock * 0.06 + phase) * 34.0
			at.y += cos(_clock * 0.16 + phase) * 5.0
		elif float(item["drift"]) < 0:
			at.y += sin(_clock * 0.52) * 3.0
		return at
	var sprite := item["node"] as Sprite2D
	var half := sprite.texture.get_size() * sprite.scale * 0.5
	at.y += sin(_clock * 0.43 + base.x * 0.021) * 2.4
	var horizontal := base.x < 0.0 or base.x > _size.x
	if horizontal:
		half.x += 52.0 if _wide_view else (32.0 if _open_sky else 14.0)
		at.x = minf(at.x, -half.x) if base.x < 0.0 else maxf(at.x, _size.x + half.x)
	else:
		half.y += 14.0
		half.x += 8.0
		at.y = minf(at.y, -half.y)
	for corridor in bridge_corridors:
		var bounds := Rect2(at - half, half * 2.0)
		if not bounds.intersects(corridor, true):
			continue
		if horizontal:
			at.y = corridor.position.y - half.y - 1.0 if base.y < corridor.get_center().y else corridor.end.y + half.y + 1.0
		else:
			at.x = corridor.position.x - half.x - 1.0 if base.x < corridor.get_center().x else corridor.end.x + half.x + 1.0
	return at

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	var view := camera.get_screen_center_position()
	_clock += delta
	for item in items:
		var base: Vector2 = item["base"]
		var speed := float(item["drift"])
		if not is_zero_approx(speed):
			var margin := 480.0 if _wide_view else 190.0
			base.x = fposmod(base.x + speed * delta + margin, _size.x + margin * 2.0) - margin
			item["base"] = base
		(item["node"] as Sprite2D).position = projected_position(item, view)

