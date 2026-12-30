extends Node2D

## A 160 × 140 miniature of the world. The creation cards and the smaller
## portraits use the same traveller, clothing shader and idle poses as play.
const SKY := preload("res://assets/world_hd/sky/high_clouds.png")
const CASTLE := preload("res://assets/world_hd/sky/castle_island.png")
const BRIDGE := preload("res://assets/world_hd/meadow/suspension.png")
const FOREST := preload("res://assets/world_hd/meadow/orchard.png")
const LEDGE := preload("res://assets/world_hd/cliffs/grassy_ledge.png")
const FLOWERS := preload("res://assets/world_hd/greenreach/flowers_white.png")
const FERN := preload("res://assets/world_hd/greenreach/wild_fern.png")
const ORE := preload("res://assets/world_hd/greenreach/crystal_rocks.png")
const CRYSTAL := preload("res://assets/world_hd/cave_tree_2.png")
const TWILIGHT := preload("res://assets/ui/skyward_dusk.png")

var hero := DirectionalSprite.new()
var _path := ""
var _gender := ""

func setup(path: String, gender: String, close_up := false) -> void:
	if _path == path and gender == _gender:
		return
	if hero.get_parent() == null:
		add_child(hero)
		texture_filter = TEXTURE_FILTER_LINEAR
	_path = path
	_gender = gender
	hero.position = Vector2(77 if path == "blade" else 80, 97)
	hero.configure_chibi("hero_" + gender, 10.0, 2.28)
	var facing := Vector2.DOWN if close_up else Vector2(1, 1)
	if path == "mystic" and not close_up:
		facing.x = -1
	hero.set_direction_vector(facing)
	hero.set_calling(path)
	hero.attire.showcase = true
	hero.set_process(not close_up)
	queue_redraw()

func _draw() -> void:
	if _path == "mystic":
		draw_texture_rect_region(TWILIGHT, Rect2(0, 0, 160, 140), Rect2(200, 0, 660, 580), Color("9bb2ff"))
	else:
		draw_texture_rect(SKY, Rect2(0, -19, 160, 160), false, Color("a6cafe"))
	match _path:
		"blade":
			draw_texture_rect(CASTLE, Rect2(5, 0, 65, 75), false)
			draw_texture_rect(BRIDGE, Rect2(-133, 16, 426, 142), false)
		"ranger":
			_tree(1, Rect2(65, -12, 122, 105), Color("8ba3ad"))
			_tree(2, Rect2(9, -15, 103, 113), Color("72948b"))
			draw_texture_rect(LEDGE, Rect2(-15, 56, 190, 92), false)
			_tree(0, Rect2(-43, -30, 128, 132))
			_tree(3, Rect2(91, -15, 124, 114))
			draw_texture_rect(FERN, Rect2(-3, 73, 52, 33), false)
			draw_texture_rect(FLOWERS, Rect2(104, 81, 49, 25), false)
		"mystic":
			draw_texture_rect(CRYSTAL, Rect2(-25, 16, 89, 84), false, Color("889efa"))
			draw_texture_rect(CRYSTAL, Rect2(95, 10, 78, 93), false, Color("a9a0ff"))
			draw_texture_rect(LEDGE, Rect2(-13, 54, 185, 102), false, Color("8494d2"))
			draw_texture_rect(ORE, Rect2(-22, 52, 88, 62), false, Color("acc4ff"))
			draw_texture_rect(ORE, Rect2(104, 45, 98, 76), false)
	draw_set_transform(hero.position, 0, Vector2(1, 0.24))
	draw_circle(Vector2.ZERO, 29, Color("21132655"), true, -1.0, true)
	draw_circle(Vector2.ZERO, 22, Color("140e2199"), true, -1.0, true)

func _tree(index: int, rect: Rect2, tint := Color.WHITE) -> void:
	var cell := FOREST.get_size() * 0.5
	var at := cell * Vector2(index % 2, floori(index / 2.0))
	draw_texture_rect_region(FOREST, rect, Rect2(at, cell), tint)
