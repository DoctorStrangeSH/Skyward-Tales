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
	_dye.set_shader_parameter("idle_loop", get_parent()._get_texture(get_parent()._chibi_path("idle")))
	_dye.set_shader_parameter("run_loop", get_parent()._get_texture(get_parent()._chibi_path("walk")))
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

const Motion := preload("res://scripts/hero_motion.gd")
const FABRIC := [Color("c81f30"), Color("197557"), Color("4737a0")]
const LIGHT := [Color("ffb756"), Color("64ffd2"), Color("9cd7ff")]
# Texture rectangle relative to the grip and its tip in the unrotated art.
const HANDLE := {
	"sword": Rect2(-7, -32, 39, 39), "staff": Rect2(-34, -47, 68, 68),
	"dagger": Rect2(-6, -28, 34, 34), "spear": Rect2(-29, -59, 80, 80),
	"hammer": Rect2(-16, -35, 44, 44),
}
const TIP := {
	"sword": Vector2(30, -30), "dagger": Vector2(24, -23), "staff": Vector2(0, -35),
	"spear": Vector2(23, -56), "hammer": Vector2(11, -25),
}
var rig := Motion.new()
var _grip := Vector2.ZERO
var _angle := 0.0
var _elbow := Vector2.ZERO
var _seated := false
var _last_weapon := ""
var _bow_pull := 0.0
var _cast_start_pull := 0.0
var _cloth_side := -1.0
var _trail := PackedVector2Array()
var _trail_age := PackedFloat32Array()

func pose(row: int, step: int, walking: bool, action: String, motion: String) -> void:
	_row = row
	_step = step
	_running = walking
	_action = action
	_motion = motion

func start_motion(name: String, seconds: float, impact: float, heading: Vector2) -> void:
	_cast_start_pull = _bow_pull
	_trail.clear()
	_trail_age.clear()
	rig.begin(name, seconds, impact, heading)

func tick(delta: float, direction: Vector2, pace: float) -> void:
	var braced := _actor != null and bool(_actor.blocking)
	rig.advance(delta, direction, pace, braced)
	var base := rig.body
	_dye.set_shader_parameter("axes", Vector4(base.x.x, base.x.y, base.y.x, base.y.y))
	_dye.set_shader_parameter("pivot", base.origin)
	_dye.set_shader_parameter("shoulders", rig.upper)
	_dye.set_shader_parameter("hem", Vector2(rig.wind, rig.flutter))
	# Pull both knees up during the airborne part of a roll.
	var stride := lerpf(rig.gait * 9.0, 3.2 + rig.phase * 2.0, rig.tuck)
	_dye.set_shader_parameter("gait", Vector4(rig.row, fposmod(rig.clock * 6.0, 8.0), stride, maxf(rig.drive, rig.tuck)))
	var side := -1.0 if rig.row >= 5 else 1.0
	var lean: Vector2 = Motion.LEAN[rig.row]
	_dye.set_shader_parameter("lean", lean * Vector2(side, 1))
	_cloth_side = lerpf(_cloth_side, -side, 1.0 - exp(-21.0 * delta))
	_hand(delta, side)
	_record_tip()
	queue_redraw()

func _hand(delta: float, side: float) -> void:
	var view := mini(rig.row, 8 - rig.row)
	var beat := TAU * rig.gait
	var swing := sin(beat) * rig.drive
	var socket: Vector2 = GRIP[view] * Vector2(side, 1)
	socket += rig.upper * 0.66
	_elbow = socket + Vector2(-1.5 * side, -7)
	var grip := socket + Vector2((3.0 * rig.drive + 4.0 * swing) * side, -absf(swing) * 3.4)
	var angle := 0.49
	match weapon:
		"staff":
			grip.x += 2.0 * side
			angle = -1.18 + 0.11 * view
		"spear", "hammer":
			angle = -1.01
		"bow":
			angle = 0.88
			grip.x += 2.0 * side
	angle += swing * 0.19 + sin(rig.clock * 3.0 - 0.7) * 0.036
	if side < 0:
		angle = PI - angle
	_bow_pull = 0.0
	var aim := rig.aim
	if rig.action == "charge" or rig.action == "cast":
		var reach := rig.charge if rig.action == "charge" else rig.cast
		if weapon == "bow":
			_bow_pull = rig.charge if rig.action == "charge" else _cast_start_pull * (1.0 - smoothstep(0, 0.10, rig.phase))
			var lift := smoothstep(0, 0.18, rig.age) if rig.action == "charge" else smoothstep(0.0, 0.52, reach)
			grip = grip.lerp(Vector2(0, -23) + aim * (19 + reach * 3 - rig.recoil * 2), lift)
			angle = lerp_angle(angle, aim.angle(), lift)
		elif weapon == "staff":
			grip = grip.lerp(Vector2(0, -29) + aim * 13.0, reach)
			angle = lerp_angle(angle, aim.angle() - rig.recoil * side * 0.52, reach)
		else:
			grip += Vector2(4 * side, -11) * reach
			angle = lerp_angle(angle, -PI * 0.5 + 0.39 * side, reach)
	elif rig.attack > 0.0:
		var strike := rig.facing if rig.action == "spin" else aim.rotated(rig.sweep)
		var reach := 14.0
		if weapon == "spear" and rig.action != "spin":
			strike = aim
			reach = 10.0 + 13.0 * (1.0 - smoothstep(0, 0.09, absf(rig.age - rig.contact)))
		var target := Vector2(0, -26) + strike * Vector2(reach, 0.85 * reach)
		grip = grip.lerp(target, rig.attack)
		angle = lerp_angle(angle, strike.angle(), rig.attack)
	elif rig.guard > 0:
		angle = lerp_angle(angle, -PI * 0.32 * side - (PI * 0.5 if side < 0 else 0.0), rig.guard)
		grip.y -= 4.5 * rig.guard
	# Keep the hand continuous across the front/back mirror seams. During a
	# timed hit the tip must reach the contact angle on the combat tick.
	var weight := 1.0 if not _seated or weapon != _last_weapon else 1.0 - exp(-32.0 * delta)
	weight = maxf(weight, rig.attack)
	_grip = _grip.lerp(grip, weight)
	_angle = lerp_angle(_angle, angle, weight)
	_seated = true
	_last_weapon = weapon

func _record_tip() -> void:
	while not _trail_age.is_empty() and _trail_age[0] + 0.079 < rig.clock:
		_trail_age.remove_at(0)
		_trail.remove_at(0)
	if rig.attack < 0.25 or not TIP.has(weapon):
		return
	var tip: Vector2 = TIP[weapon]
	var point := rig.body * (_grip + Vector2.from_angle(_angle) * tip.length())
	if not _trail.is_empty() and point.distance_to(_trail[-1]) < 1:
		return
	_trail.append(point)
	_trail_age.append(rig.clock)

func _draw() -> void:
	var row := rig.row
	var view := mini(row, 8 - row)
	var flip := -1.0 if row >= 5 else 1.0
	var mirror := Transform2D(0.0, Vector2(flip, 1.0), 0.0, Vector2.ZERO)
	var shift: Vector2 = Motion.LEAN[row] * maxf(rig.drive, rig.tuck) + rig.upper * Vector2(flip, 1)
	if row == 7:
		shift += Vector2.ONE * (1.0 - rig.drive)
	if _style == 0:
		draw_set_transform_matrix(rig.body)
		_scarf(Vector2((shift.x + view * 2) * flip, -36 + shift.y))
	draw_set_transform_matrix(rig.body * mirror)
	if not _blonde and _style != 1:
		_overlay(view, 3, shift + Vector2.UP * (3 if view in [1, 2] else 2))
	_overlay(view, _style, shift + Vector2.DOWN)
	if rig.action not in ["roll", "faint"]:
		draw_set_transform_matrix(Transform2D.IDENTITY)
		for i in range(1, _trail.size()):
			var fade := smoothstep(0, 0.077, 0.077 - (rig.clock - _trail_age[i]))
			draw_line(_trail[i - 1], _trail[i], Color(LIGHT[_style], 0.37 * fade), 6.0 * fade + 0.1, true)
			draw_line(_trail[i - 1], _trail[i], Color("fffada", 0.85 * fade), 1.8, true)
		draw_set_transform_matrix(rig.body)
		_arms(view, flip)

func _overlay(view: int, layer: int, shift: Vector2) -> void:
	# The loose end of the crimson scarf is drawn separately.
	var inset := 18 if layer == 0 else 0
	var src := Rect2(view * 64 + inset, layer * 72, 64 - inset, 72)
	draw_texture_rect_region(_fabric, Rect2(Vector2(-32 + inset, -87) + shift, src.size), src)

func _scarf(anchor: Vector2) -> void:
	var edge := PackedVector2Array()
	var lining := PackedVector2Array()
	var folds := PackedVector2Array()
	for i in 10:
		var t := i / 9.0
		var sway := sin(rig.clock * 5.2 - t * 5.3) * t
		var p := anchor + Vector2(_cloth_side * (26.0 + rig.drive * 7.0) * t + rig.wind * t * t,
			(6 - 7 * rig.drive) * t + sway * (2.1 + rig.drive) + (rig.flutter - 2 * rig.attack) * t)
		var width := 3.35 - t * 0.95
		edge.append(p - Vector2(0, width))
		lining.append(p + Vector2(0, width))
		folds.append(p + Vector2(0, width * 0.35))
	for i in range(1, edge.size()):
		_strip(edge, lining, i, Color("61102a"))
		_strip(edge, folds, i, Color("d9272b") if i < 7 else Color("af1626"))
	draw_polyline(edge, Color("ff7943"), 1.05, true)
	draw_line(edge[8], lining[8], Color("ffe18a"), 1.15, true)

func _strip(top: PackedVector2Array, bottom: PackedVector2Array, i: int, color: Color) -> void:
	# A turn briefly folds the ribbon edge-on.
	if absf(top[i].x - top[i - 1].x) > 0.05:
		draw_colored_polygon(PackedVector2Array([top[i - 1], top[i], bottom[i], bottom[i - 1]]), color)

func _arms(view: int, side: float) -> void:
	if not _shield.is_empty() and (view < 3 or rig.guard > 0.1):
		var shield: Texture2D = SHIELDS.get(_shield, SHIELDS.guard_shield)
		var center := Vector2((-13 + 4 * view) * side, -25) + rig.upper * 0.72
		center = center.lerp(Vector2(0, -29) + rig.facing * 12.0, rig.guard)
		var extent := Vector2(24, 26) * (1.0 + rig.guard * 0.18)
		draw_texture_rect(shield, Rect2(center - extent * 0.5, extent), false)
	var joint := _elbow
	if rig.attack > 0 or rig.cast > 0 or rig.charge > 0:
		joint = joint.lerp(Vector2(0, -28) + (_grip - Vector2(0, -28)) * 0.44, maxf(rig.attack, maxf(rig.cast, rig.charge)))
	if joint.distance_to(_grip) > 6.5:
		draw_line(joint, _grip, Color("251525"), 6.4, true)
		draw_line(joint, _grip, FABRIC[_style], 4.2, true)
		draw_line(joint + Vector2.UP, _grip + Vector2.UP, Color("f0c484"), 0.92, true)
	var tip: Vector2 = TIP.get(weapon, Vector2.RIGHT)
	var angle := _angle - tip.angle()
	draw_set_transform_matrix(rig.body * Transform2D(angle, _grip))
	if weapon == "bow":
		_bow()
	elif HANDLE.has(weapon):
		draw_texture_rect(WEAPONS[weapon], HANDLE[weapon], false)
		var intensity := maxf(rig.charge, rig.cast)
		if weapon == "staff" or intensity > 0.0:
			_spark(tip, intensity, Color("64e0ff") if weapon == "staff" else LIGHT[_style])
	# Tiny bronze glove and the near edge of the cuff.
	draw_circle(Vector2.ZERO, 3.55, Color("26192c"))
	draw_circle(Vector2(0, -0.5), 2.75, Color("a45730"))
	draw_line(Vector2(-2, -1.6), Vector2(1.5, -2.0), Color("ffdb88"), 1.2, true)

func _bow() -> void:
	# Leave off the baked bowstring. The new string meets the arrow nock
	# while the limbs flex under tension, then snaps back on release.
	var bend := _bow_pull * 2.0
	draw_texture_rect_region(WEAPONS.bow, Rect2(-17 - bend, -25 + bend, -33 - bend, 50 - 2 * bend), Rect2(0, 0, 42, 64))
	var upper := Vector2(-16 - bend, -21 + bend)
	var lower := Vector2(-16 - bend, 21 - bend)
	var snap := 0.0
	if rig.action == "cast":
		snap = sin(rig.age * 84.0) * exp(-rig.age * 22.0) * 4.0
	var nock := Vector2(-16 - _bow_pull * 11 + snap, 0)
	draw_polyline(PackedVector2Array([upper, nock, lower]), Color("ffedbc", 0.55 + _bow_pull * 0.38), 0.9, true)
	if rig.action == "charge":
		var end := nock + Vector2(42, 0)
		draw_line(nock, end, Color("502335"), 2.4, true)
		draw_line(nock, end, Color("efd293"), 1.1, true)
		draw_colored_polygon(PackedVector2Array([end + Vector2(-4, -3), end + Vector2(4, 0), end + Vector2(-4, 3)]), Color("e2ffff"))
		draw_circle(nock, 3.0, Color("733b28"))
		if _bow_pull > 0.65:
			_spark(end, _bow_pull * 0.49, LIGHT[1])

func _spark(tip: Vector2, amount: float, hue: Color) -> void:
	var radius := 3.0 + sin(rig.clock * 5.1) * 1.36 + amount * 6.5
	var glow := Vector2.ONE * radius * 2.35
	draw_texture_rect(GroundShadows.blob(), Rect2(tip - glow, glow * 2), false, Color(hue, 0.38))
	for i in 2:
		var ray := Vector2.from_angle(PI * 0.5 * i + rig.clock * 1.65) * radius
		var normal := ray.orthogonal() * 0.16
		draw_colored_polygon(PackedVector2Array([tip - ray, tip + normal, tip + ray, tip - normal]), Color("e9ffff"))
	if amount > 0.1:
		for i in 5:
			var mote := Vector2.from_angle(TAU / 5 * i - rig.clock * 4.5)
			draw_circle(tip + mote * radius * 1.48, 1.4 * amount, Color("fff6cc"))
