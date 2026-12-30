extends Node2D
class_name SnareTrap

## Ranger's trap: snaps shut on the first foe that steps in — damage and
## 2.5 s rooted (a rooted foe counts as chilled for "Раскол").

const LIFETIME := 45.0
const RADIUS := 14.0
const Pixels := preload("res://scripts/combat_pixels.gd")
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
	# Fireflies mark the exact trigger radius. Amber during the final
	# five seconds, then the jaws fold together over the trigger plate.
	var pulse := maxf(0.0, 1.0 - (LIFETIME - _life) * 2.0)
	var light := 0.5 + 0.5 * sin(_life * 11.0) if _life < 5.0 else 0.8
	var mark := Color("ffcc4a") if _life < 5.0 else GLOW
	Pixels.glow(self, Vector2(0, 1), 33.0, Color("1f1633d3"), 0.72)
	if _snapped:
		modulate.a = 1.0 - smoothstep(0.35, 0.8, _snap_anim)
	else:
		Pixels.glow(self, Vector2.ZERO, RADIUS * 2, Color(mark, pulse))
		for i in 8:
			var at := Vector2.from_angle(PI * (i + 0.5) / 4.0) * RADIUS
			Pixels.glow(self, at, 8, Color(mark, light))
			Pixels.stamp(self, "star" if _life < 5.0 else "sky", at, 0.59, light)
	var gap := lerpf(4.0, 0.0, smoothstep(0.0, 0.1, _snap_anim))
	Pixels.stamp(self, "trigger", Vector2.ZERO)
	Pixels.stamp(self, "jaw", Vector2.UP * gap)
	draw_set_transform(Vector2.ZERO, PI)
	Pixels.stamp(self, "jaw", Vector2.UP * gap)
