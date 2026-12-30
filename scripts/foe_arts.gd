extends Node2D

## A signature move temporarily replaces steering and the ordinary attack.
## The host calls tick() inside its own physics update. This also keeps area
## attacks paused with cutscenes, dialogue, rest and region transitions.
const Beasts := preload("res://scripts/beast_atlas.gd")
const Catalog := preload("res://scripts/foe_moves.gd")
const Pattern := preload("res://scripts/foe_pattern.gd")
const Marks := preload("res://scripts/foe_marks.gd")
const ACTIVE_GROUP := &"active_foe_arts"
const FLASH := 0.21
const RECOVERY := 0.42

# Read by the animated body. Progress is local to the current phase.
var phase := ""
var progress := 0.0
var aim := Vector2.DOWN
var kind := ""
var cooldown := 0.85
var pattern := Pattern.new()
var windup := 0.0
var elapsed := 0.0
var _actor: SlimeEnemy
var _target: Node2D
var _sparks: Node2D
var _turn := 0
var _boss := false
var _legend := false
var _element := ""
var _tint := Color.WHITE
var _landed := false
var _impact_at := -1.0
var _recovery := RECOVERY

static func title(id: String) -> String:
	return str(Catalog.MOVES[id][0]) if Catalog.MOVES.has(id) else ""

static func hint(id: String) -> String:
	return str(Catalog.MOVES[id][1]) if Catalog.MOVES.has(id) else ""

static func identify(foe: SlimeEnemy) -> String:
	return Beasts.kind_of(foe)

func _ready() -> void:
	_actor = get_parent() as SlimeEnemy
	top_level = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index = -1
	hide()

func cancel() -> void:
	if phase.is_empty():
		return
	phase = ""
	progress = 0.0
	_target = null
	cooldown = maxf(cooldown, 0.9)
	hide()
	if is_in_group(ACTIVE_GROUP):
		remove_from_group(ACTIVE_GROUP)

func tick(delta: float, player: Node2D) -> bool:
	var imp := _actor is LootImp
	if not is_instance_valid(player) or not player.is_physics_processing() or _actor.health <= 0 or _actor.is_queued_for_deletion() \
			or _actor.invulnerable or _actor.blind_time_left > 0.0 or _actor.slow_factor <= 0.12 \
			or (not imp and _actor.brain_state != SlimeEnemy.BrainState.CHASE):
		cancel()
		return false
	if not phase.is_empty():
		if not is_instance_valid(_target) or _target != player or _target.is_queued_for_deletion():
			cancel()
			return false
		return _advance(delta)
	if _actor.attack_state != SlimeEnemy.AttackState.NONE:
		return false
	cooldown = maxf(0.0, cooldown - delta)
	if cooldown > 0.0 or (not imp and _actor.attack_cooldown > _actor.attack_cooldown_duration * 0.7):
		return false
	# Special identity is applied after _ready by the hunt or boss encounter.
	kind = identify(_actor)
	if not Catalog.MOVES.has(kind):
		return false
	var data: Array = Catalog.MOVES[kind]
	_boss = Catalog.BOSSES.has(kind)
	_legend = _actor.has_meta("legend")
	var reach := float(data[3])
	if _actor.global_position.distance_squared_to(player.global_position) > reach * reach:
		return false
	# Limit overlapping tells in a pack. Bosses always have priority.
	if not _boss and not _legend and get_tree().get_node_count_in_group(ACTIVE_GROUP) >= 2:
		cooldown = 0.35
		return false
	if _actor._line_blocked(player.global_position):
		cooldown = 0.25
		return false
	_begin(player, data)
	return true

func _begin(player: Node2D, data: Array) -> void:
	_target = player
	global_position = _actor.global_position
	var offset := player.global_position - global_position
	var lead := (player as CharacterBody2D).velocity if player is CharacterBody2D else Vector2.ZERO
	aim = offset.normalized() if not offset.is_zero_approx() else Vector2.DOWN
	var furious := _actor.health * 2 <= _actor.max_health
	pattern.build(kind, offset, lead, furious, _turn, _actor.elite_id == "fierce" and not _boss)
	_turn += 1
	_element = str(data[2])
	_tint = Catalog.TINTS[_element]
	windup = float(data[4])
	_recovery = RECOVERY
	if _actor.elite_id == "swift":
		_recovery *= 0.55
	elif _actor.elite_id == "stone":
		windup += 0.12
	phase = "windup"
	progress = 0.0
	elapsed = 0.0
	_landed = false
	_impact_at = -1.0
	_actor.velocity = Vector2.ZERO
	_actor.visual.set_direction_vector(-aim if kind == "loot_imp" else aim)
	_actor.visual.set_moving(false)
	if _boss or _legend:
		GameAudio.play("cast_orb", -10.0, 0.08)
	else:
		GameAudio.play("dash", -14.0, 0.1)
	# Keep the area marks below the actors. Only the brief strike passes
	# over feet and scenery, including bridges that share the actors' layer.
	if _sparks == null:
		_sparks = Node2D.new()
		_sparks.z_index = 8
		_sparks.draw.connect(_draw_sparks)
		add_child(_sparks)
	add_to_group(ACTIVE_GROUP)
	show()
	queue_redraw()
	_sparks.queue_redraw()

func _advance(delta: float) -> bool:
	elapsed += delta
	_actor.velocity = Vector2.ZERO
	var remaining := windup + pattern.last - elapsed
	if elapsed < windup:
		progress = elapsed / windup
	else:
		var beat := elapsed - windup
		var next_beat := pattern.last
		for zone in pattern.zones:
			if zone.fired:
				continue
			if beat < zone.delay:
				next_beat = minf(next_beat, zone.delay)
				continue
			zone.fired = true
			if _impact_at < zone.delay:
				_impact_at = zone.delay
				_impact()
			if not _landed and kind != "loot_imp" and zone.contains(_target.global_position - global_position):
				_hit()
				if phase.is_empty():
					return true
		if beat - _impact_at < FLASH:
			phase = "strike"
			progress = (beat - _impact_at) / FLASH
		elif remaining > 0.0:
			phase = "windup"
			progress = inverse_lerp(_impact_at + FLASH, next_beat, beat)
		else:
			phase = "recover"
			progress = clampf((-remaining - FLASH) / _recovery, 0.0, 1.0)
			if progress >= 1.0:
				_finish()
	queue_redraw()
	if elapsed >= windup:
		_sparks.queue_redraw()
	return true

func _impact() -> void:
	var sound := "hit"
	match _element:
		"fire", "forge":
			sound = "cast_fire"
		"wind", "tide":
			sound = "gust"
		"echo", "bone":
			sound = "cast_ice"
		"spark", "void", "gold":
			sound = "cast_lightning"
	if kind == "loot_imp":
		sound = "pickup"
		_actor.move_and_collide(-aim * 41.0)
		Vfx.sparkle(_actor.get_parent(), _actor.global_position)
	GameAudio.play(sound, -7.0 if _boss else -10.0, 0.08)
	if _impact_at == 0.0:
		# Skeleton._physics_process recognises this as a shield opening.
		_actor.attack_cooldown = maxf(_actor.attack_cooldown, _actor.attack_cooldown_duration)
		Vfx.burst(_actor.get_parent(), _actor.global_position + Vector2.UP * 9.0,
			[Color.WHITE, _tint, Color(_tint, 0.0)], 10 if _boss else 6, 50.0, 0.31)

func _hit() -> void:
	if not _target.has_method("take_damage") or _actor._line_blocked(_target.global_position):
		return
	# Dodge avoids this beat only. A successful parry interrupts the whole
	# sequence, and a damaging cast can connect at most once regardless of
	# how many of its lanes overlap.
	var hero := _target as PlayerCharacter
	if hero != null and (hero.health <= 0 or hero.scene_hold or hero.dodge_time_left > 0.0):
		return
	var before := hero.health if hero != null else 0
	var parrying := hero != null and hero.parry_left > 0.0
	var damage := _actor.attack_damage
	if _boss:
		damage = maxi(11, roundi(damage * 0.90))
	elif not _legend:
		damage = maxi(4, roundi(damage * 1.1))
	_landed = true
	_target.take_damage(damage, _actor)
	if hero == null:
		return
	if parrying and hero.parry_left <= 0.0:
		cancel()
		return
	if hero.health >= before or hero.health <= 0 or hero.blocking:
		return
	var push := float(Catalog.MOVES[kind][6])
	var outward := global_position.direction_to(hero.global_position)
	if push < 0:
		push = maxf(push, -maxf(0.0, hero.global_position.distance_to(global_position) - 15.0))
	hero.move_and_collide((aim if outward.is_zero_approx() else outward) * push)
	if _boss and _actor.get_parent().has_method("shake"):
		_actor.get_parent().shake(2.6, 0.18)

func _finish() -> void:
	if _actor.elite_id == "swift":
		_actor.move_and_collide(aim.orthogonal() * (16.0 if _turn % 2 == 0 else -16.0))
	elif _actor.elite_id == "stone" and _landed and _actor.ward_hits < 1:
		_actor.receive_ward(1)
	cancel()
	cooldown = float(Catalog.MOVES[kind][5])
	if _actor.health * 2 <= _actor.max_health and (_boss or _legend):
		cooldown *= 0.8
	_actor.attack_cooldown = maxf(0.35, _actor.attack_cooldown)

func _draw() -> void:
	if phase.is_empty():
		return
	# Later beats do not light up on top of the imminent one. This matters
	# especially for alternating floor tiles and the returning ring.
	for zone in pattern.zones:
		var lead := windup if zone.delay <= 0.0 else minf(windup, 0.57)
		var t := elapsed - (windup + zone.delay - lead)
		if t >= 0.0 and t < lead + Marks.AFTER:
			Marks.paint(self, zone, t, lead, _tint, _element)
	if elapsed < windup:
		Marks.gather(self, _actor.global_position - global_position, progress, _tint, _boss or _legend)

func _draw_sparks() -> void:
	if phase.is_empty():
		return
	for zone in pattern.zones:
		var age := elapsed - windup - zone.delay
		if age >= 0.0 and age < Marks.AFTER:
			Marks.burst(_sparks, zone, age / Marks.AFTER, _element, _tint)
