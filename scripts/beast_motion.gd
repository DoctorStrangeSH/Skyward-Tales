extends Sprite2D

## The combat controller owns time and targeting. This layer follows that
## clock, keeping the feet at the collision origin as the silhouette changes.
const Art := preload("res://scripts/beast_atlas.gd")
const LENGTH := {
	"slime": 30, "wolf": 41, "windtail": 38, "shaman": 44,
	"bat": 36, "wisp": 34, "sentinel": 43, "loot_imp": 35,
	"toad": 38, "crab": 37, "golem": 49, "skeleton": 39,
	"ember_hound": 43, "magma_golem": 51, "ash_cultist": 42, "shade": 40,
	"guardian": 78, "echo": 80, "tempest": 85, "vail": 60,
	"bog_king": 72, "crab_king": 78, "giant": 82, "crypt_lord": 73,
	"ash_lord": 82, "forge_titan": 86, "pattern_voice": 84, "pattern_shade": 86,
	"ore_golem": 55, "slime_king": 60, "dusk_wolf": 64, "giant_toad": 65,
	"stone_crab": 64, "rock_breaker": 71, "spark_hound": 63, "devourer": 89,
	"adit_guardian": 63, "tower_champion": 72, "pattern_anchor": 38, "abyss_mirror": 54,
	"abyss": 80, "vault_warden": 78, "cistern_keeper": 68, "storm_warden": 76,
}
const FLY := ["bat", "wisp", "sentinel", "shade", "echo", "tempest",
	"pattern_voice", "pattern_shade", "devourer", "storm_warden", "pattern_anchor", "abyss_mirror"]
const HOP := ["slime", "toad", "slime_king", "giant_toad"]
const RUN := ["wolf", "windtail", "ember_hound", "dusk_wolf", "spark_hound", "loot_imp"]

var kind := ""
var pose := 0
var _enemy: SlimeEnemy
var _clock := 0.0
var _stride := 0.0
var _stride_speed := 0.0
var _unit := 1.0
var _edge := 0.0
var _hurt_left := 0.0
var _swing := 0.0
var _swing_time := 0.0
var _direction := Vector2.LEFT
var _clockwise := -1.0
var _lean := 0.0
var _travel := Vector2.ZERO
var _stretch := Vector2.ONE
var _aerial := false
var _spring := false
var _sprint := false

func bind(actor: SlimeEnemy) -> void:
	_enemy = actor
	name = "Beast"
	use_parent_material = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_clock = fposmod(actor.position.dot(Vector2(0.135, 0.071)), TAU)
	_stride = _clock
	# Subclasses finish setting up their old directional controllers and
	# encounter scripts apply legend/warden tags after the base _ready().

func _equip(id: String) -> void:
	kind = id
	texture = Art.portrait(kind)
	if texture == null:
		_enemy.visual.self_modulate.a = 1.0
		_enemy.combat_feedback.actor = _enemy.visual
		return
	_enemy.visual.self_modulate.a = 0.0
	_enemy.combat_feedback.actor = self
	_aerial = kind in FLY
	_spring = kind in HOP
	_sprint = kind in RUN
	_edge = float(LENGTH[kind]) * (0.90 if LENGTH[kind] >= 55 else 0.84)
	if _enemy.has_meta("bounty"):
		_edge *= 1.3
	elif not _enemy.elite_id.is_empty() and not Art.SPECIAL_NAMES.has(kind):
		_edge *= 1.13
	_unit = _edge / maxf(texture.get_height(), texture.get_width())
	_update_bar_position()
	_enemy.combat_feedback.queue_redraw()

# Measure from the current pose, including the lift during a leap.
func _update_bar_position() -> void:
	var head := _travel.y - float(texture.get_height()) * _unit * _stretch.y
	var feedback := _enemy.combat_feedback
	var above := floorf(head) - 8.0
	if feedback.bar_y != above:
		feedback.bar_y = above
		feedback.queue_redraw()

func strike(direction: Vector2, duration: float) -> void:
	_direction = direction.normalized()
	_swing_time = maxf(0.1, duration)
	_swing = _swing_time

func hurt() -> void:
	_hurt_left = 0.16

func _process(delta: float) -> void:
	if _enemy.has_meta("fair_target"):
		set_process(false)
		return
	var id := Art.kind_of(_enemy)
	if id != kind:
		_equip(id)
	if texture == null:
		return
	if not _enemy.is_physics_processing():
		delta = 0.0
	_clock += delta
	_hurt_left = maxf(0.0, _hurt_left - delta)
	_swing = maxf(0.0, _swing - delta)
	var visual := _enemy.visual
	var facing := Vector2.DOWN.rotated(-TAU * visual.direction_index / 8.0)
	var arts := _enemy.arts
	var phase := arts.phase
	var t := arts.progress
	if not phase.is_empty():
		facing = -arts.aim if kind == "loot_imp" else arts.aim
	elif _enemy.attack_state != SlimeEnemy.AttackState.NONE:
		facing = _enemy.attack_direction
		if _enemy.attack_state == SlimeEnemy.AttackState.WINDUP:
			phase = "windup"
			t = 1.0 - _enemy.attack_timer / maxf(0.01, _enemy.attack_windup_duration)
		else:
			phase = "strike"
			t = 1.0 - _enemy.attack_timer / maxf(0.01, _enemy.attack_lunge_duration)
	elif _swing > 0.0:
		facing = _direction
		t = 1.0 - _swing / _swing_time
		phase = "strike" if t < 0.6 else "recover"
		t = t / 0.6 if t < 0.6 else (t - 0.6) / 0.4
	elif not visual.is_moving and _enemy.brain_state == SlimeEnemy.BrainState.CHASE and _enemy.attack_cooldown > 0.0 and _enemy.attack_cooldown < 0.18:
		phase = "windup"
		t = 1.0 - _enemy.attack_cooldown / 0.18
	if absf(facing.x) > 0.1:
		_clockwise = signf(facing.x)
	flip_h = _clockwise > 0
	var pace := clampf(_enemy.velocity.length() / 50.0, 0.55, 1.8)
	var moving := visual.is_moving and phase.is_empty()
	_stride_speed = move_toward(_stride_speed, 1.0 if moving else 0.0, delta * 9.0)
	_stride += delta * (13.0 if _sprint else 9.5) * pace * _stride_speed
	var step := maxf(0.0, sin(_stride)) * _stride_speed
	var float_y := (9.0 + sin(_clock * 3.2) * 2.4) if _aerial else 0.0
	var lift := step * (6.0 if _spring else 2.5)
	var lean := sin(_stride) * 0.054 * _stride_speed
	var squash := cos(_clock * 3.3) * (0.046 if _spring else 0.017)
	var shift := Vector2.ZERO
	pose = 1 if step > 0.16 else 0
	if _aerial:
		pose = 1 if (sin(_clock * 14.0) > 0.0 if kind == "bat" else moving) else 0
		lean = 0.035 * sin(_clock * 3.2) + _stride_speed * 0.09
	elif _spring:
		squash += (0.12 - 0.27 * step) * _stride_speed
	elif _sprint:
		lean += _stride_speed * 0.05
		lift = absf(sin(_stride)) * _stride_speed * 2.7
	match phase:
		"windup":
			var load_up := smoothstep(0.0, 0.85, t)
			pose = 2
			lean = -0.105 * load_up
			shift = -facing * _edge * 0.06 * load_up
			squash = (0.19 if _spring else 0.068) * load_up
			lift = (6.0 * t) if _aerial else 0.0
		"strike":
			pose = 3
			var power := 1.0 - t * t * 0.6
			lean = power * 0.12
			shift = facing * _edge * 0.15 * power
			lift = sin(PI * t) * (6.5 if _sprint or _spring else 1.5)
			squash = -0.04 * power
		"recover":
			pose = 1 if t < 0.44 else 0
			squash = (1.0 - t) * 0.075
			lean = -0.06 * sin(PI * t)
	var recoil := sin(PI * _hurt_left / 0.16)
	shift.x -= _clockwise * recoil * 2.2
	shift.y -= lift + float_y
	var ease := 1.0 - exp(-delta * (33.0 if phase == "strike" else 21.0))
	_lean = lerpf(_lean, _clockwise * (lean - recoil * 0.09), ease)
	_travel = _travel.lerp(shift, ease)
	_stretch = _stretch.lerp(Vector2(1.0 + squash * 0.68, 1.0 - squash), ease)
	texture = Art.pose(kind, pose)
	offset.y = -texture.get_height() * 0.5
	scale = _stretch * _unit / visual.scale
	position = _travel / visual.scale
	rotation = _lean
	_update_bar_position()
