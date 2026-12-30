extends Node2D
class_name CliffRim

## Overhanging rock shelves, ivy, moss, waterfalls and suspended bridges.
## Art in assets/world_hd/cliffs, from cliff_art.py and extract_skies.sh.

const DIR := "res://assets/world_hd/cliffs/"
const TILE := 240.0
## The grassy lip of the tile lies this many world pixels below its top.
const LIP := 14.0
var _wind: ShaderMaterial
var _clock := 0.0
var bridge_lamps: Array[Sprite2D] = []

func _process(delta: float) -> void:
	if _wind != null:
		_clock += delta
		_wind.set_shader_parameter("clock", _clock)
		for lamp in bridge_lamps:
			lamp.frame = int(_clock * 8.0) % 8

static func available() -> bool:
	return ResourceLoader.exists(DIR + "cliff_high.png")

static func has_shores(region_id: String) -> bool:
	return region_id in ["greenreach", "moonlit_grove", "haven"] and available()

func _sprite(file: String, at: Vector2, z: int = 0) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(file if file.begins_with("res://") else DIR + file)
	sprite.centered = false
	sprite.scale = Vector2.ONE * 0.5
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.position = at
	sprite.z_index = z
	add_child(sprite)
	return sprite

## `gaps` — x positions of bridges on the southern edge.
## Outlets are authored in terrain.waterfalls. No random streams from dry grass.
func setup(map_size: Vector2, region_id: String, gaps: Array = [], outlets: Array = [], outlet_scene: PackedScene = null) -> void:
	z_index = -99
	_wind = ShaderMaterial.new()
	_wind.shader = preload("res://assets/shaders/ivy_sway.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(region_id + "rim")
	# Distribute the overlap evenly, avoiding a thin slice at the far corner.
	var count := ceili((map_size.x + 72.0) / (TILE - 12.0))
	var step := (map_size.x + 72.0) / count
	for i in count:
		var x := -40.0 + i * step
		var tile := _sprite("cliff_high.png" if rng.randf() < 0.75 else "cliff_low.png", Vector2(x, map_size.y - LIP))
		tile.flip_h = rng.randf() < 0.5
		tile.scale.x = (step + 12.0) / tile.texture.get_width()
		# Vary the hanging length, keeping the sod against the playable edge.
		tile.scale.y *= rng.randf_range(0.85, 1.37)
		tile.position.y = map_size.y - 2.0 * LIP * tile.scale.y - rng.randf_range(0.0, 5.0)
	# A second, darker shelf beneath the bright sod gives the cliff a broken
	# lower silhouette and depth in the gaps between the rock columns.
	for i in count:
		var side := "falling" if i % 2 == 0 else "rising"
		var height := rng.randf_range(0.35, 0.48)
		var shelf := _sprite("cliff_slope_%s_right.png" % side, Vector2(i * step - 36, map_size.y - 184 * height), -2)
		shelf.scale = Vector2((step + 4.0) / shelf.texture.get_width(), height)
		shelf.modulate = Color(0.68, 0.71, 0.82)
	# Greenery over the edge.
	var x := rng.randf_range(10.0, 60.0)
	while x < map_size.x - 30.0:
		var file: String = ["ivy_a.png", "ivy_b.png", "moss.png", "ivy_a.png"][rng.randi() % 4]
		var ivy := _sprite(file, Vector2(x, map_size.y - 12.0 + rng.randf_range(0.0, 7.0)), 1)
		ivy.flip_h = rng.randf() < 0.5
		ivy.scale *= rng.randf_range(0.86, 1.26)
		if file.begins_with("ivy"):
			ivy.scale.y *= rng.randf_range(1.2, 1.9)
			ivy.material = _wind
		x += rng.randf_range(65.0, 140.0)
	# The authored scene is the source of truth when present, never an extra layer.
	if outlet_scene != null:
		var authored := outlet_scene.instantiate() as Node2D
		if authored != null:
			authored.name = "AuthoredWaterfalls"
			authored.z_index = 2
			add_child(authored)
			for child in authored.get_children():
				if child is IslandWaterfall and not _outlet_clear(child.position.x, child.stream_width, map_size.x, gaps):
					child.queue_free()
			return
	# Explicit springs in the cliff face; the stream disappears into the clouds.
	for outlet in outlets:
		var fx := float(outlet.get("x", map_size.x * 0.5))
		if fx < 32.0 or fx > map_size.x - 32.0:
			continue
		var clear := true
		for gap in gaps:
			clear = clear and absf(float(gap) - fx) > 90.0
		if not clear:
			continue
		var fall := IslandWaterfall.new()
		fall.name = "Waterfall_%d" % get_child_count()
		fall.position = Vector2(fx, map_size.y - 6.0)
		fall.z_index = 2
		fall.setup(float(outlet.get("width", 64.0)), float(outlet.get("drop", 240.0)), rng.randf_range(0.0, 2.0), float(outlet.get("speed", 1.0)))
		add_child(fall)

## The side pieces overhang the map and fade into its grass. All rock
## faces and vines draw below the player and interactive objects.
func add_shores(size: Vector2, gates: Array, region_id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(region_id + ":shore")
	var shore := ShaderMaterial.new()
	shore.shader = preload("res://assets/shaders/shore.gdshader")
	shore.set_shader_parameter("map_size", size)
	var x := -44.0
	while x < size.x:
		var grass := _sprite("grassy_ledge.png", Vector2(x, -rng.randf_range(10, 20)))
		grass.material = shore
		grass.scale *= rng.randf_range(0.84, 1.16)
		grass.flip_h = rng.randf() > 0.5
		x += grass.scale.x * 184.0
	for side in [-1, 1]:
		var edge_x := 0.0 if side < 0 else size.x
		var y := -18.0
		var bend := rng.randf_range(-PI, PI)
		while y < size.y - 10.0:
			# Short scallops give way to larger headlands, leaving room
			# behind the hanging vines for blue sky and the next island.
			var reach := 31.0 + 13.0 * sin(y * 0.026 + bend) + rng.randf_range(-6, 12)
			if region_id != "greenreach":
				reach *= 0.70
			if side < 0 and region_id == "greenreach" and y > 640 and y < 907:
				y = 907
			var rock := _sprite("cliff_corner.png", Vector2(edge_x, y))
			rock.material = shore
			rock.flip_h = side < 0
			rock.scale = Vector2(rng.randf_range(0.53, 0.72), rng.randf_range(0.48, 0.69))
			rock.position.x += reach * side - (rock.texture.get_width() * rock.scale.x if side > 0 else 0.0)
			if rng.randf() < 0.35:
				var spur := _sprite("cliff_pillar.png", Vector2(edge_x, y + 44.0))
				spur.material = shore
				spur.scale = Vector2.ONE * rng.randf_range(0.19, 0.29)
				spur.position.x += side * (reach - 6.0) - spur.texture.get_width() * spur.scale.x * 0.5
			if rng.randf() < 0.70 and not (region_id == "greenreach" and side < 0 and 430 < y and y < 730):
				var ivy := _sprite("ivy_a.png" if rng.randf() > 0.5 else "ivy_b.png", Vector2(edge_x + side * reach - 18.0, y + 45.0), -2)
				ivy.scale = Vector2(0.45, rng.randf_range(0.63, 1.18))
				ivy.material = _wind
				ivy.flip_h = side > 0
			y += rng.randf_range(44, 76)
	if region_id == "greenreach":
		_western_springs()
	# A single continuous rope bridge replaces the one painted in each
	# obsolete side strip. Line the centre boards up with the gate's trail.
	for gate in gates:
		var point: Array = gate["position"]
		var west := float(point[0]) < 80.0
		if not west and float(point[0]) < size.x - 120.0:
			continue
		var factor := 1.0 if region_id == "greenreach" else 0.74
		var start := -318.0 * factor if west else size.x - 12.0 * factor
		var bridge := _sprite("res://assets/world_hd/meadow/suspension.png", Vector2(start, float(point[1]) - 83 * factor), 3)
		bridge.name = "WestBridge" if west else "EastBridge"
		bridge.scale = Vector2(330, 150) / bridge.texture.get_size() * factor
		bridge.flip_h = not west
		var lamp := Sprite2D.new()
		lamp.texture = load("res://assets/world_hd/props/lodge_lantern.png")
		lamp.hframes = 4
		lamp.vframes = 2
		lamp.scale = Vector2.ONE * 0.73 * factor
		lamp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		lamp.flip_h = not west
		lamp.position = Vector2(-19 if west else size.x + 19, float(point[1]) - 43 * factor)
		lamp.z_index = 4
		bridge_lamps.append(lamp)
		add_child(lamp)

func _outlet_clear(x: float, width: float, map_width: float, gaps: Array) -> bool:
	if x - width * 0.5 < 0.0 or x + width * 0.5 > map_width:
		return false
	for gap in gaps:
		if absf(float(gap) - x) < maxf(90.0, width * 0.5 + 32.0):
			return false
	return true

## Min and max corners of each band. Used by terrain, physics and pathfinding.
const COVE := [
	Vector4(0, 715, 33, 929), Vector4(33, 730, 65, 925),
	Vector4(65, 742, 108, 922), Vector4(108, 753, 154, 915),
	Vector4(154, 752, 201, 904), Vector4(201, 765, 223, 893),
]

func _western_springs() -> void:
	var bank := Node2D.new()
	bank.name = "TwinSprings"
	bank.z_index = 2
	add_child(bank)
	for y in [487, 541, 641]:
		var shoulder := _sprite("cliff_corner.png", Vector2(-33, y))
		shoulder.flip_h = true
		shoulder.scale = Vector2(0.39, 0.47)
	for i in COVE.size():
		var r: Vector4 = COVE[i]
		var at := Vector2(r.x - 12, r.y - 17)
		var shelf := _sprite("cliff_high.png", at, 1)
		shelf.region_enabled = true
		shelf.region_rect = Rect2(i * 42, 0, (r.z - r.x + 22) * 2, 181)
		shelf.flip_h = i % 2 == 1
		shelf.scale.y = 0.54 + 0.09 * sin(i * 2.4)
		var ivy := _sprite("ivy_a.png" if i % 2 == 0 else "ivy_b.png", at + Vector2(1, 10), 2)
		ivy.scale = Vector2(0.38, 0.57)
		ivy.material = _wind
		var other := _sprite("grassy_ledge.png", Vector2(r.x - 8, r.w - 8))
		other.scale = Vector2((r.z - r.x + 16) / other.texture.get_width(), 0.34)
	# Broken columns interrupt the straight seams where two shelves overlap.
	for spot in [Vector2(-30, 696), Vector2(-11, 718), Vector2(21, 724),
			Vector2(51, 735), Vector2(96, 741), Vector2(144, 746), Vector2(188, 752)]:
		var pillar := _sprite("cliff_pillar.png", spot, 2)
		pillar.scale = Vector2(0.16, 0.20 + 0.035 * sin(spot.x))
		pillar.flip_h = spot.x > 0
	for y in [762, 814, 869]:
		var rock := _sprite("cliff_corner.png", Vector2(196, y))
		rock.scale = Vector2(0.42, 0.49)
		rock.flip_h = true
	for start in [Vector2(88, 751), Vector2(187, 763)]:
		var spring := IslandWaterfall.new()
		spring.position = start
		spring.setup(13.0, 102.0, start.x * 0.01)
		bank.add_child(spring)
	for x in [-35, 40, 133]:
		var cloud := _sprite("res://assets/world_hd/sky/cloud_bank.png", Vector2(x, 785 + 10 * sin(x)), 3)
		cloud.scale = Vector2(147, 106) / cloud.texture.get_size()
		cloud.modulate = Color(1.13, 1.08, 1.16, 0.84)
