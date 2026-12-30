extends RefCounted
## Static scenery, below actors, navigation and combat marks. The room outlines
## come from the same rectangles as the floor to keep every passage open.

static func decorate(world: Node2D, terrain: Dictionary, region_id: String) -> void:
	if terrain.get("style", "") not in ["cave", "crypt", "magma"] or terrain.get("art_style", "") == "lodge":
		return
	var layer := CavernLayer.new()
	layer.name = "CavernDetails"
	layer.z_index = -95
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	layer.map = terrain
	layer.forge = region_id == "forge_depths"
	for box in terrain.get("rooms", []):
		layer.rooms.append(Rect2(box[0], box[1], box[2], box[3]))
	world.add_child(layer)


class CavernLayer extends Node2D:
	const Pixels := preload("res://scripts/combat_pixels.gd")
	const HD := "res://assets/world_hd/"
	var map: Dictionary
	var rooms: Array[Rect2] = []
	var forge: bool
	var textures := {}

	func _prop(file: String, base: Vector2, height: float, tint := Color.WHITE, flip := false) -> void:
		if not textures.has(file):
			textures[file] = load(HD + file + ".png")
		var tex: Texture2D = textures[file]
		var width := height * tex.get_width() / tex.get_height()
		draw_texture_rect(tex, Rect2(base - Vector2(width * 0.5, height), Vector2(-width if flip else width, height)), false, tint)

	func _inside(point: Vector2) -> bool:
		for room in rooms:
			if room.has_point(point):
				return true
		return false

	func _draw() -> void:
		if map.style == "cave":
			var index := 0
			for anchor in map.get("trees", []):
				_geode(Vector2(anchor[0], anchor[1] + 9), index)
				index += 1
			return
		for block in map.get("blockers", []):
			var size := Vector2(block.size[0], block.size[1])
			if size.y == 16:
				draw_rect(Rect2(Vector2(block.center[0], block.center[1]) - size * 0.5, size), Color("1109188a"))
		for room in rooms:
			var start := room.position.x
			var y := room.position.y
			for x in range(int(start), int(room.end.x) + 1, 16):
				if x == int(room.end.x) or _inside(Vector2(x + 8, y - 8)) or _inside(Vector2(x + 8, y - 32)):
					if x > start:
						_wall(Vector2(start, y + 6), x - start)
					start = x + 16
		for prop in map.get("props", []):
			if prop.kind == "crypt_torch":
				_light(Vector2(prop.position[0], prop.position[1]))

	func _geode(at: Vector2, index: int) -> void:
		var side := -1 if index % 2 else 1
		Pixels.glow(self, at, 156, Color("49b7ff9a"), 0.64)
		Pixels.glow(self, at, 96, Color("120823ed"), 0.33)
		_prop("greenreach/rocks", at + Vector2(-22 * side, 1), 25, Color("958bed"), true)
		_prop("greenreach/crystal_rocks", at + Vector2(26 * side, -5), 37 + index % 3 * 5, Color("99cdff"), side < 0)
		_prop("greenreach/wild_fern", at + Vector2(-29 * side, 6), 18, Color("71b9fb"))
		_prop("greenreach/cream_mushrooms", at + Vector2(31 * side, 7), 13, Color("9cdeff"))
		Pixels.glow(self, at + Vector2(34 * side, -29), 57, Color("76e3ff87"))
		Pixels.stamp(self, "sky", at + Vector2(34 * side, -31 - index % 3 * 5), 0.7)

	func _wall(at: Vector2, span: float) -> void:
		var count := ceili(span / 110.0)
		var step := span / count
		var hue := Color("bd6755") if forge else Color("8c92bb")
		var cliff := preload("res://assets/world_hd/cliffs/cliff_high.png")
		for i in count:
			var box := Rect2(at + Vector2(i * step - 2, -38), Vector2(step + 4, 38))
			draw_texture_rect_region(cliff, box, Rect2(0, 27, 480, 154), hue)
		if span < 64:
			return
		for edge in [0, 1]:
			var end := at + Vector2(13 if edge == 0 else span - 13, 0)
			var inward := 1 if edge == 0 else -1
			if span >= 96 and not _inside(end + Vector2(10 * inward, -50)):
				_prop("greenreach/rocks", end + Vector2(11 * inward, -32), 23, hue.darkened(0.35), edge == 0)
				_prop("props/cistern_rubble", end + Vector2(29 * inward, -30), 13, hue)
			if map.get("art_style", "") == "mine":
				_prop("props/mine_timber", end, 35)
			elif forge:
				_prop("magma_tree_1", end, 30, Color("f49e83"))
				Pixels.glow(self, end + Vector2.UP * 14, 88, Color("ff571d86"))
			else:
				_prop("props/cistern_column", end, 40, Color("b0b7df"), edge == 0)
				_prop("cliffs/ivy_a", end + Vector2(5, -12), 28, Color("76a1bd"))
			_prop("props/cistern_rubble", end + Vector2(-5, 3), 10, hue)

	func _light(base: Vector2) -> void:
		var center := base + Vector2.UP * 26
		Pixels.glow(self, center, 152, Color("ff832c80"))
		_prop("props/cistern_torch", base, 33)
		Pixels.glow(self, center, 49, Color("ffd66bae"))
		Pixels.stamp(self, "fire", center + Vector2.UP * 3, 0.8)
