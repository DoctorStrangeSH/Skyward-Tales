extends Node2D
class_name SnareTrap

## Ranger's trap: snaps shut on the first foe that steps in — damage and
## 2.5 s rooted (a rooted foe counts as chilled for "Раскол").

const LIFETIME := 45.0
const RADIUS := 14.0
const BRONZE := Color("d38c37")
const INK := Color("291831")
const STEEL := Color("c5e1ef")
const GLOW := Color("8affe4")

var game: SkywardGame
var damage: int = 12
var _life: float = LIFETIME
var _snapped: bool = false
var _snap_anim: float = 0.0

func _physics_process(delta: float) -> void:
	_life -= delta
	if _snapped:
		_snap_anim += delta
		if _snap_anim > 0.8:
			queue_free()
		queue_redraw()
		return
	if _life <= 0.0:
		queue_free()
		return
	if _life >= LIFETIME - 0.6 or _life < 5.0:
		queue_redraw()
	for enemy in game._living_enemies():
		if enemy.global_position.distance_to(global_position) <= RADIUS:
			_snap(enemy)
			return

func _snap(enemy: SlimeEnemy) -> void:
	_snapped = true
	enemy.take_damage(damage)
	if is_instance_valid(enemy) and enemy.health > 0:
		enemy.apply_slow(0.05, 2.5)
		enemy.combat_feedback.show_reaction("КАПКАН!")
	GameAudio.play("hit", -2.0, 0.2)
	Vfx.burst(game, global_position, [Color(0.9, 0.9, 0.95), Color(0.6, 0.5, 0.4), Color(0.5, 0.4, 0.3, 0)], 10, 60.0, 0.3)
	queue_redraw()

func _draw() -> void:
	# The four quarter arcs mark the actual trigger radius. The trap flashes
	# during the last five seconds, then folds and fades after triggering.
	var pulse := maxf(0.0, 1.0 - (LIFETIME - _life) * 2.0)
	var light := 0.5 + 0.5 * sin(_life * 11.0) if _life < 5.0 else 0.8
	var mark := Color("ffcc4a") if _life < 5.0 else GLOW
	if _snapped:
		modulate.a = 1.0 - smoothstep(0.35, 0.8, _snap_anim)
	else:
		draw_circle(Vector2.ZERO, RADIUS, Color(mark, 0.15 * pulse))
		for i in 4:
			var start := PI * 0.5 * i + 0.16
			draw_arc(Vector2.ZERO, RADIUS, start, start + PI * 0.5 - 0.32, 12, Color(INK, 0.54), 2.1, true)
			draw_arc(Vector2.ZERO, RADIUS, start, start + PI * 0.5 - 0.32, 12, Color(mark, light), 1.1, true)
	var gap := lerpf(6.5, 1.0, smoothstep(0.0, 0.1, _snap_anim))
	draw_line(Vector2(-10, 0), Vector2(10, 0), INK, 4.0)
	draw_line(Vector2(-10, 0), Vector2(10, 0), BRONZE, 2.0)
	for side: int in [-1, 1]:
		var jaw := PackedVector2Array([Vector2(-10, 0), Vector2(-7, gap * side), Vector2(7, gap * side), Vector2(10, 0)])
		draw_polyline(jaw, INK, 3.6, true)
		draw_polyline(jaw, STEEL, 1.7, true)
		for x in range(-6, 7, 4):
			var tooth := Vector2(x, gap * side)
			draw_colored_polygon(PackedVector2Array([tooth + Vector2.LEFT * 1.4, tooth + Vector2(0, -side * 3.0), tooth + Vector2.RIGHT * 1.4]), STEEL)
		var pin := Vector2(side * 10, 0)
		draw_circle(pin, 2.4, INK)
		draw_circle(pin, 1.5, BRONZE)
	draw_circle(Vector2.ZERO, 3.0, INK)
	draw_circle(Vector2.ZERO, 2.2, BRONZE)
	draw_circle(Vector2.ZERO, 1.25, mark)
