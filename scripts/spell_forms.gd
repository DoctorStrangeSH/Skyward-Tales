extends RefCounted
class_name SpellForms

## Stage 20: spells that are not bolts. A spell in data/spells.json with a
## "form" key is cast here instead of as a MagicBolt:
##   wave  — «Огненная волна»: a fan of fire in front of the hero, burns;
##   wall  — «Ледяная стена»: ice blocks across the aim that stop foes,
##           slow whoever touches them and shatter with a blow at the end;
##   orb   — «Шаровая молния»: a slow orb that zaps foes near it.
## Every hit goes through `hit()` — the same path as a bolt: elemental
## damage, reactions (by the base spell of the element), gear procs and
## the hero's target for the crew.

const Pixels := preload("res://scripts/combat_pixels.gd")
const WORLD_LAYER := 4
const BASE_SPELL := {"fire": "fireball", "ice": "frostbolt", "lightning": "chain_lightning"}

## Casts a form spell; returns false when it can't be cast here.
static func cast(game: SkywardGame, spell_id: String, spell: Dictionary, direction: Vector2, damage: int) -> bool:
	match str(spell.get("form", "")):
		"wave":
			fire_wave(game, spell, direction, damage)
		"wall":
			ice_wall(game, spell, direction, damage)
		"orb":
			ball_lightning(game, spell, direction, damage)
		_:
			return false
	return true

static func enemies(game: SkywardGame) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for node in game.get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if enemy != null and is_instance_valid(enemy) and not enemy.is_queued_for_deletion() and enemy.has_method("take_damage"):
			if not ("health" in enemy) or int(enemy.get("health")) > 0:
				out.append(enemy)
	return out

## One hit of a form spell on one foe.
static func hit(game: SkywardGame, enemy: Node2D, damage: int, element: String) -> void:
	if enemy == null or not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
		return
	if enemy.has_method("take_elemental_damage"):
		enemy.take_elemental_damage(damage, element)
	else:
		enemy.take_damage(damage)
	if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
		return
	if enemy.has_method("react_to_spell"):
		enemy.react_to_spell(str(BASE_SPELL.get(element, "fireball")))
	if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
		game.on_spell_hit(enemy)
		game.note_hero_target(enemy)

# --- Огненная волна -----------------------------------------------------

static func fire_wave(game: SkywardGame, spell: Dictionary, direction: Vector2, damage: int) -> Array[Node2D]:
	var origin := game.player.global_position
	var radius := float(spell.get("radius", 96.0))
	var half := deg_to_rad(float(spell.get("arc", 110.0)) * 0.5)
	var burn := int(spell.get("burn_damage", 3)) + game.player.get_burn_damage_bonus()
	var burn_time := float(spell.get("burn_duration", 2.5))
	var struck: Array[Node2D] = []
	for enemy in enemies(game):
		var to := enemy.global_position - origin
		if to.length() > radius or (to.length() > 10.0 and absf(direction.angle_to(to)) > half):
			continue
		struck.append(enemy)
	for enemy in struck:
		hit(game, enemy, damage, "fire")
		if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
			if enemy.has_method("apply_burning"):
				enemy.apply_burning(burn, burn_time)
			if enemy.has_method("apply_knockback"):
				enemy.apply_knockback((enemy.global_position - origin).normalized(), 70.0)
	_wave_visual(game, origin, direction, radius, half)
	return struck

static func _wave_visual(game: SkywardGame, origin: Vector2, direction: Vector2, radius: float, half: float) -> void:
	var fan := FireSweep.new()
	fan.z_index = 30
	fan.add_to_group("region_actor")
	fan.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	fan.aim = direction
	fan.radius = radius
	fan.half = half
	game.add_child(fan)
	fan.global_position = origin

class FireSweep extends Node2D:
	const FIRE := preload("res://assets/world_hd/vfx/fireball.png")
	var aim := Vector2.RIGHT
	var radius := 0.0
	var half := 0.0
	var age := 0.0

	func _process(delta: float) -> void:
		age += delta
		if age >= 0.6:
			queue_free()
		else:
			queue_redraw()

	func _draw() -> void:
		var count := maxi(5, roundi(radius * 2.0 * half / 11))
		for i in count:
			var t := maxf(0.0, age - 0.04 * (i % 3))
			if t <= 0.0:
				continue
			var light := 1.0 - smoothstep(0.17, 0.52, t)
			var ray := aim.rotated(half * ((i + 0.5) * 2.0 / count - 1.0))
			var step := 1.0 - pow(1.0 - minf(1.0, t * 3.8), 2)
			var reach := radius * lerpf(0.21, 0.93 + 0.07 * sin(i * 5.2), step)
			var at := ray * reach + Vector2.UP * t * 16.0
			var length := minf(reach, 28 + 7 * cos(i * 3.7 + t * 8))
			Pixels.glow(self, at, 33.0, Color("ff7326", light * 0.85))
			Pixels.stamp(self, "ember", at + Vector2.UP * (i % 5 + t * 24), 0.7, light)
			draw_set_transform(at, ray.angle() + 0.12 * sin(i + t * 12.0))
			draw_texture_rect(Pixels.effect(FIRE), Rect2(-length * 0.79, -length * 0.24, length, length * 0.48), false, Color(Color.WHITE, light))
			draw_set_transform(Vector2.ZERO)

# --- Ледяная стена ------------------------------------------------------

static func ice_wall(game: SkywardGame, spell: Dictionary, direction: Vector2, damage: int) -> Node2D:
	var blocks := int(spell.get("blocks", 5))
	var step := float(spell.get("block_size", 14.0))
	var center := game.player.global_position + direction * float(spell.get("distance", 50.0))
	var across := direction.orthogonal()
	var wall := IceWall.new()
	wall.game = game
	wall.damage = damage
	wall.lifetime = float(spell.get("duration", 6.0))
	wall.slow = float(spell.get("slow_multiplier", 0.45))
	wall.slow_time = float(spell.get("slow_duration", 1.5)) + game.player.get_slow_duration_bonus()
	game.add_child(wall)
	wall.global_position = center
	var foes := enemies(game)
	for i in blocks:
		var offset := across * step * (float(i) - float(blocks - 1) * 0.5)
		var at := center + offset
		# A foe standing on the spot is frozen in place instead of walled in.
		var trapped: Node2D = null
		for enemy in foes:
			if enemy.global_position.distance_to(at) < step * 0.8:
				trapped = enemy
				break
		if trapped != null:
			hit(game, trapped, damage, "ice")
			if is_instance_valid(trapped) and trapped.has_method("apply_slow"):
				trapped.apply_slow(0.1, 1.5)
			continue
		if game.player.global_position.distance_to(at) < step:
			continue
		wall.add_block(offset, step)
	Vfx.burst(game, center, Vfx.SPELL_COLORS["frostbolt"], 18, 60.0, 0.5)
	return wall

class IceWall extends Node2D:
	var game: SkywardGame
	var damage := 10
	var lifetime := 6.0
	var slow := 0.45
	var slow_time := 1.5
	var block_offsets: Array[Vector2] = []
	var _size := 14.0
	var _tick := 0.0

	func add_block(offset: Vector2, size: float) -> void:
		_size = size
		block_offsets.append(offset)
		var body := StaticBody2D.new()
		body.collision_layer = SpellForms.WORLD_LAYER
		body.collision_mask = 0
		body.position = offset
		body.add_to_group("ice_wall")
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(size, size)
		shape.shape = rect
		body.add_child(shape)
		# Three faceted shards form one block. Their foot and the centre
		# of the collision shape stay paired as the wall rises.
		for i in range(-1, 2):
			var shard := Sprite2D.new()
			shard.texture = preload("res://assets/world_hd/props/echo_crystal.png")
			shard.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			var height := size * (1.42 if i == 0 else 0.86) * (1.0 + 0.1 * sin(block_offsets.size() * 5.1 + i))
			shard.scale = Vector2.ONE * (height / shard.texture.get_height())
			shard.rotation = i * 0.35
			shard.flip_h = i < 0
			shard.modulate = Color("d9ffff") if i != 0 else Color.WHITE
			shard.position = Vector2(i * size * 0.34, size * 0.4 - height * 0.5)
			body.add_child(shard)
		body.scale = Vector2(1, 0.2)
		add_child(body)
		body.create_tween().tween_property(body, "scale", Vector2.ONE, 0.15)

	func _ready() -> void:
		z_index = 2
		y_sort_enabled = false

	func _physics_process(delta: float) -> void:
		lifetime -= delta
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.25
			for enemy in SpellForms.enemies(game):
				if touching(enemy.global_position) and enemy.has_method("apply_slow"):
					enemy.apply_slow(slow, slow_time)
		if lifetime <= 0.0:
			shatter()

	func touching(at: Vector2) -> bool:
		for offset in block_offsets:
			if at.distance_to(global_position + offset) < _size * 1.4:
				return true
		return false

	## The wall breaks into shards that hurt everyone next to it.
	func shatter() -> void:
		set_physics_process(false)
		for enemy in SpellForms.enemies(game):
			if touching(enemy.global_position):
				SpellForms.hit(game, enemy, maxi(1, damage / 2), "ice")
		for offset in block_offsets:
			Vfx.burst(game, global_position + offset, Vfx.SPELL_COLORS["frostbolt"], 10, 70.0, 0.45)
		queue_free()

# --- Шаровая молния -----------------------------------------------------

static func ball_lightning(game: SkywardGame, spell: Dictionary, direction: Vector2, damage: int) -> Node2D:
	var orb := LightningOrb.new()
	orb.game = game
	orb.damage = damage
	orb.velocity = direction * float(spell.get("projectile_speed", 70.0))
	orb.lifetime = float(spell.get("duration", 3.2))
	orb.radius = float(spell.get("zap_radius", 56.0))
	orb.targets = int(spell.get("zap_targets", 2)) + game.player.get_chain_targets_bonus()
	orb.interval = float(spell.get("zap_interval", 0.35))
	game.add_child(orb)
	orb.global_position = game.player.global_position + direction * 12.0
	return orb

class LightningOrb extends Node2D:
	var game: SkywardGame
	var damage := 6
	var velocity := Vector2.ZERO
	var lifetime := 3.2
	var radius := 56.0
	var targets := 2
	var interval := 0.35
	var zaps := 0
	var _tick := 0.1
	var _t := 0.0

	func _ready() -> void:
		z_index = 30
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		Pixels.wake(self, Vector2.ZERO, velocity.normalized(), _t * velocity.length(), Color("ce89ff"), "spark")
		draw_set_transform(Vector2.ZERO, _t * 3.0)
		var seal := Pixels.effect(preload("res://assets/world_hd/vfx/arcane_sphere.png"))
		draw_texture_rect(seal, Rect2(-9, -9, 18, 18), false)

	func _physics_process(delta: float) -> void:
		_t += delta
		queue_redraw()
		lifetime -= delta
		global_position += velocity * delta
		scale = Vector2.ONE * (1.0 + 0.12 * sin(_t * 18.0))
		_tick -= delta
		if _tick <= 0.0:
			_tick = interval
			zap()
		if lifetime <= 0.0:
			Vfx.burst(game, global_position, Vfx.SPELL_COLORS["chain_lightning"], 16, 70.0, 0.4)
			queue_free()

	## Strikes the nearest foes around the orb.
	func zap() -> int:
		var near: Array[Node2D] = []
		for enemy in SpellForms.enemies(game):
			if enemy.global_position.distance_to(global_position) <= radius:
				near.append(enemy)
		near.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
		var count := 0
		for enemy in near.slice(0, targets):
			var at: Vector2 = enemy.global_position
			SpellForms.hit(game, enemy, damage, "lightning")
			if is_instance_valid(enemy) and enemy.has_method("apply_shock"):
				enemy.apply_shock(1.0)
			_flash(at)
			count += 1
		zaps += count
		if count > 0:
			GameAudio.play("cast_lightning", -16.0)
		return count

	func _flash(to_point: Vector2) -> void:
		Pixels.flash(game, global_position, to_point + Vector2.UP * 9)
