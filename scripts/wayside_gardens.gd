extends RefCounted

## Group low plants on the shady side of trunks, along the banks and in
## pockets beside a trail. No extra colliders, interactive items or paths.
const ART := {
	"shrub": ["meadow/flowering_shrub", 0.18], "moss": ["meadow/mossy_rocks", 0.16],
	"silver": ["meadow/silver_grass", 0.115], "fern": ["greenreach/wild_fern", 0.85],
	"lip": ["greenreach/grassy_lip_b", 0.92], "cap": ["greenreach/cream_mushrooms", 0.67],
	"white": ["greenreach/flowers_white", 0.11], "gold": ["greenreach/flowers_gold", 0.105],
	"rock": ["greenreach/rocks", 0.155], "blue": ["greenreach/blue_rock_flowers", 0.74],
	"stones": ["meadow/small_stone_scatter", 1.0], "bell": ["props/lodge_bluebells", 0.78],
}
const FLOWERS := ["shrub", "lip", "white", "gold", "blue", "moss"]
const PALETTES := {
	"night": ["fern", "cap", "blue", "bell", "shrub", "silver"],
	"marsh": ["moss", "cap", "fern", "lip", "bell"],
	"mountain": ["rock", "silver", "moss", "bell"],
	"spires": ["silver", "white", "rock", "blue"],
	"coast": ["rock", "white", "silver", "gold"],
	"ash": ["stones", "rock", "stones"],
	"rift": ["silver", "rock", "stones"],
}

var world: Node2D
var terrain: Dictionary
var rng := RandomNumberGenerator.new()
var types: Array
var safe: Rect2
var reserved: Array[Rect2] = []
var style: String

func decorate(scene: Node2D, region: String) -> void:
	world = scene
	terrain = world.terrain
	style = RegionCatalog.style(region)
	types = PALETTES.get(style, FLOWERS)
	rng.seed = hash("gardens:" + region)
	safe = Rect2(Vector2.ZERO, world.map_size()).grow(-float(terrain.get("edge_margin", 0.0)) - 20)
	if region == "greenreach":
		# The village has an individually painted and planted garden.
		reserved.append(Rect2(0, 390, 975, 555))
	for block in terrain.get("blockers", []):
		var size := SkywardGame._vec(block.size)
		reserved.append(Rect2(SkywardGame._vec(block.center) - size * 0.5, size).grow(16))
	for pond in terrain.get("ponds", []):
		reserved.append(world._pond_box(pond).grow(7))
	var layout := RegionCatalog.get_region(region)
	for group in ["chests", "resource_nodes", "gates", "npcs", "herbs"]:
		for item in layout.get(group, []):
			reserved.append(Rect2(SkywardGame._vec(item.position) - Vector2(30, 30), Vector2(60, 60)))
	for anchor in terrain.get("trees", []):
		if rng.randf() < 0.56:
			_bed(SkywardGame._vec(anchor) + Vector2(18 * _side(), 14))
	for pond in terrain.get("ponds", []):
		if not pond.has("circle"):
			continue
		var box: Rect2 = world._pond_box(pond)
		for i in 7:
			var angle := TAU * (i + rng.randf_range(0.1, 0.87)) / 7.0
			_bed(box.get_center() + Vector2.from_angle(angle) * (box.size.x * 0.5 + 16))
	for route in terrain.get("trails", []):
		for index in range(1, route.size()):
			var start := SkywardGame._vec(route[index - 1])
			var end := SkywardGame._vec(route[index])
			var across := (end - start).normalized().orthogonal()
			var distance := rng.randf_range(55, 96)
			while distance < start.distance_to(end) - 25.0:
				_bed(start.move_toward(end, distance) + across * rng.randf_range(38, 64) * _side())
				distance += rng.randf_range(96, 155)

func _side() -> float:
	return 1.0 if rng.randf() < 0.5 else -1.0

func _clear(at: Vector2) -> bool:
	if not safe.has_point(at):
		return false
	for rect in reserved:
		if rect.has_point(at):
			return false
	return not world._near_trail(terrain.get("trails", []), at, 26.0)

func _bed(at: Vector2) -> void:
	if not _clear(at):
		return
	var side := _side()
	for i in rng.randi_range(2, 3):
		var spot := at + Vector2(side * i * 12.0, rng.randf_range(-6, 6))
		if i > 0 and not _clear(spot):
			continue
		var key: String = types[rng.randi() % types.size()]
		var plant: Array = ART[key]
		var sway := 0.0 if key in ["rock", "stones", "moss", "cap"] else 3.0
		var factor := float(plant[1]) * rng.randf_range(0.78, 1.08) * (1.0 if i == 0 else 0.71)
		var sprig: Sprite2D = world._add_sprite(plant[0] + ".png", spot, sway, factor)
		sprig.z_index = -94
		sprig.flip_h = side > 0
		match style:
			"night", "rift": sprig.modulate = Color(0.67, 0.82, 1.08)
			"ash": sprig.modulate = Color(0.85, 0.57, 0.53)
			"marsh": sprig.modulate = Color(0.84, 0.94, 0.84)
	reserved.append(Rect2(at - Vector2(37, 28), Vector2(74, 56)))
