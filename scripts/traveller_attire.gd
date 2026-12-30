extends Node2D

## Painted at the same scale as tools/art/hero_hd.py. Coordinate (0, 0)
## is the foot line, 108 px from the top of the original 128 x 128 cell.
const PALETTE := preload("res://assets/shaders/traveller.gdshader")
const MANTLES := preload("res://assets/world_hd/travellers/mantles.svg")
const DEFAULTS := {"blade": "sword", "ranger": "bow", "mystic": "staff"}
const WEAPONS := {
	"sword": preload("res://assets/world_hd/travellers/gilded_sword.png"),
	"bow": preload("res://assets/world_hd/travellers/longbow.png"),
	"staff": preload("res://assets/world_hd/travellers/arcane_staff.png"),
	"dagger": preload("res://assets/icons/shadow_dagger.png"),
	"spear": preload("res://assets/icons/guard_spear.png"),
	"hammer": preload("res://assets/icons/smith_hammer.png"),
}
const SHIELDS := {
	"wooden_shield": preload("res://assets/icons/wooden_shield.png"),
	"iron_shield": preload("res://assets/icons/iron_shield.png"),
	"guard_shield": preload("res://assets/icons/guard_shield.png"),
	"sky_aegis": preload("res://assets/icons/sky_aegis.png"),
	"crab_aegis": preload("res://assets/icons/crab_aegis.png"),
}
static var _fabric: Texture2D
# The run sheets lean farther into the stride than the idle ones.
const LEAN := [
	Vector2(2, 4), Vector2(4, 6), Vector2(5, 7), Vector2(4, 9),
	Vector2(0, 10), Vector2(3, 7), Vector2(3, 9), Vector2(4, 9)
]
const GRIP := [Vector2(12, -23), Vector2(13, -23), Vector2(6, -23), Vector2(10, -24), Vector2(13, -25)]
var calling := "blade"
var weapon := ""
var _dye := ShaderMaterial.new()
var _actor: Node
var _shield := ""
var _style := 0
var _blonde := false
var _row := 0
var _step := 0
var _running := false
var _action := ""
var _motion := ""

func _ready() -> void:
	var actor := get_parent().get_parent()
	if actor != null and actor.has_method("weapon_kind") and actor.has_signal("stats_changed"):
		_actor = actor
		_actor.connect("stats_changed", _equip)
		_equip()

func fit(id: String, blonde: bool) -> void:
	# Match the density of the painted character and keep seams smooth at a
	# fractional camera zoom. Share a single atlas across actors and menus.
	if _fabric == null:
		var art := MANTLES.get_image()
		if art.is_compressed():
			art.decompress()
		art.resize(320, 288, Image.INTERPOLATE_LANCZOS)
		art.generate_mipmaps()
		_fabric = ImageTexture.create_from_image(art)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	calling = id if DEFAULTS.has(id) else "blade"
	_blonde = blonde
	_style = ["blade", "ranger", "mystic"].find(calling)
	_dye.shader = PALETTE
	_dye.set_shader_parameter("calling", _style)
	_dye.set_shader_parameter("blonde", blonde)
	get_parent().material = _dye
	_equip()
	queue_redraw()

func _equip() -> void:
	show_equipment(_actor)

func show_equipment(actor: Node) -> void:
	var next: String = DEFAULTS[calling]
	var shield := "wooden_shield" if calling == "blade" else ""
	if actor != null:
		next = actor.weapon_kind()
		shield = str(actor.equipment.get("offhand", ""))
	if next != weapon or shield != _shield:
		weapon = next
		_shield = shield
		queue_redraw()

func pose(row: int, step: int, walking: bool, action: String, motion: String) -> void:
	if _row == row and _step == step and _running == walking and _action == action and _motion == motion:
		return
	_row = row
	_step = step
	_running = walking
	_action = action
	_motion = motion
	queue_redraw()

func _draw() -> void:
	var row := (_row + _step) % 8 if _action == "spin" or _motion == "spin" else _row
	var view := mini(row, 8 - row)
	var flip := -1.0 if row >= 5 else 1.0
	var mirror := Transform2D(0.0, Vector2(flip, 1.0), 0.0, Vector2.ZERO)
	var base := _action_pose(flip) * mirror
	var running := (_running and _action.is_empty()) \
		or (_action in ["slash1", "slash2"] and _step in [1, 2, 3]) \
		or (_action == "roll" and _step > 0 and _step < 9)
	var shift: Vector2 = LEAN[row] if running else Vector2.ZERO
	if row == 7 and not running:
		shift += Vector2(1, 1)
	draw_set_transform_matrix(base)
	if not _blonde and _style != 1:
		_overlay(view, 3, shift + Vector2.UP * (3 if view in [1, 2] else 2))
	_overlay(view, _style, shift + Vector2.DOWN)
	if _action.is_empty() or _action == "cast" or _motion == "spin":
		_arms(base, view, running)

func _overlay(view: int, layer: int, shift: Vector2) -> void:
	var src := Rect2(view * 64, layer * 72, 64, 72)
	draw_texture_rect_region(_fabric, Rect2(Vector2(-32, -87) + shift, src.size), src)

## Match the turns, jumps, lunges and lean of the painted action frames.
func _action_pose(side: float) -> Transform2D:
	if _action.is_empty() or _action == "spin":
		return Transform2D.IDENTITY
	var direction := Vector2.DOWN.rotated(-TAU * _row / 8.0)
	var offset := Vector2.ZERO
	var angle := 0.0
	var stretch := Vector2.ONE
	match _action:
		"slash1", "slash2":
			offset = direction * Vector2(1, 0.7) * [-3, 5, 11, 12, 7, 2][_step]
			angle = side * 0.6 * [4, -6, -10, -8, -3, 0][_step]
		"cast":
			offset = direction * Vector2(1, 0.75) * [-2, -3, 2, 4, 1][_step]
			stretch.y = [1, 1.02, 1.03, 1, 1][_step]
		"charge":
			stretch.y = [0.97, 0.94, 0.92, 0.94][_step]
			stretch.x = 2.0 - stretch.y
		"hit":
			offset = direction * Vector2(-1, -0.7) * [5, 8, 4, 1][_step]
			angle = -side * [6, 9, 4, 0][_step]
		"roll":
			angle = (1.0 if _row == 0 else -side) * 40 * _step
			offset.y = -6 * sin(PI * _step / 9.0)
			if _step > 0 and _step < 9:
				stretch *= 0.8
		"faint":
			var t := minf(1.0, _step / 7.0)
			offset = Vector2(side * 10, 4) * t
			angle = -side * 86 * t * t
	var pivot := Vector2(0, -34)
	return Transform2D(-deg_to_rad(angle), pivot + offset) * Transform2D(0, stretch, 0, -pivot)

func _arms(base: Transform2D, view: int, running: bool) -> void:
	var grip: Vector2 = GRIP[view]
	var bob := sin(_step * TAU / (9.0 if running else 8.0))
	grip.y += bob * (2 if running else 1)
	if running:
		grip += Vector2([1, 1, 7, 5, 0][view], -1)
	if not _shield.is_empty() and view < 3:
		var shield: Texture2D = SHIELDS.get(_shield, SHIELDS.guard_shield)
		draw_texture_rect(shield, Rect2(-25 + 4 * view, grip.y - 15, 24, 26), false)
	var rect: Rect2
	var angle := 0.0
	match weapon:
		"staff":
			rect = Rect2(-34, -47, 68, 68)
			angle = 0.38 + 0.15 * view if view < 3 else 0.51
			grip.x += 2
			if _action == "cast":
				angle += [0.0, -0.2, 0.17, 0.35, 0.16][_step]
		"bow":
			rect = Rect2(-31, -27, -49, 49)
			angle = 0.88 if _action.is_empty() else 0.0
			grip.x += 2
			if _action == "cast":
				grip += Vector2(13, -9)
		"spear":
			rect = Rect2(-29, -59, 80, 80)
		"hammer":
			rect = Rect2(-16, -35, 44, 44)
		_:
			rect = Rect2(-7, -32, 39, 39)
			angle = 1.28
	if _motion in ["spin", "slash1", "slash2"]:
		var aim := Vector2.DOWN.rotated(-TAU * view / 8.0)
		var sweep := 0.0
		if _motion != "spin" and weapon != "spear":
			sweep = (-1.0 if _motion == "slash2" else 1.0) * [-1.6, -1.05, 0.0, 0.87, 1.39][_step]
		angle = aim.angle() + PI * 0.5 + sweep - float({"dagger": 0.8, "hammer": 0.35, "spear": 0.26}.get(weapon, 0.0))
		grip = Vector2(2, -30) + aim.rotated(sweep) * (17 if weapon == "spear" and _step == 2 else 11)
	draw_set_transform_matrix(base * Transform2D(angle, grip))
	draw_texture_rect(WEAPONS.get(weapon, WEAPONS.sword), rect, false)
	if weapon == "bow" and _motion == "charge":
		draw_line(Vector2(-21, -2), Vector2(10, -2), Color("43212b"), 2.8)
		draw_line(Vector2(-21, -2), Vector2(10, -2), Color("f5cc7e"), 1.3)
		draw_colored_polygon(PackedVector2Array([Vector2(7, -5), Vector2(15, -2), Vector2(7, 1)]), Color("ceecff"))
