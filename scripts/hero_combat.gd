extends RefCounted
class_name HeroCombat

## Split out of main.gd (Этап 18, tech debt). Every SkywardGame member is
## reached through `game`; main.gd keeps one-line wrappers with the old names.

const ChargeSight := preload("res://scripts/charge_sight.gd")
const Trail := preload("res://scripts/weapon_trail.gd")
const PERFECT_WINDOW := 0.24
const PERFECT_MULT := 1.25
const IMPULSE_REACH := 110.0
const IMPULSE_COOLDOWN := 0.7
const PERFECT_TIP := "На золотой отметке отпустите кнопку, чтобы нанести на 25% больше урона."

var _sight: ChargeSight

var game: SkywardGame

func _init(owner_game: SkywardGame) -> void:
	game = owner_game

func _update_spell_hud() -> void:
	game._update_mouse_slots()
	if game.player.has_bow() and game.hud.spell_label != null:
		var ready := game.cast_cooldown_remaining <= 0.0
		game.hud.spell_label.text = "Лук · ПКМ · удерживать — прицельный" + (" · ГОТОВО" if ready else "")
		game.hud.spell_label.modulate = Color.WHITE
		game.hud.spell_cooldown_bar.value = 1.0 - (game.cast_cooldown_remaining / game.cast_cooldown_total if game.cast_cooldown_total > 0.0 else 0.0)
		return
	if not game.magic_unlocked():
		if game.hud.spell_label != null:
			game.hud.spell_label.modulate = Color.WHITE
			if game.player.has_staff():
				game.hud.spell_label.text = "Посох · ПКМ — Импульс"
				game.hud.spell_cooldown_bar.value = 1.0 - game.cast_cooldown_remaining / IMPULSE_COOLDOWN
			else:
				game.hud.spell_label.text = "%s · ЛКМ · удерживать — вихрь" % weapon_profile()["name"]
				game.hud.spell_cooldown_bar.value = 1.0 - game.attack_cooldown / (SkywardGame.SLASH_COOLDOWN * 2.0)
		return
	var spell: Dictionary = game.spell_definitions.get(game.selected_spell_id, {})
	game.hud.update_spell(str(spell.get("name", game.selected_spell_id)), int(spell.get("mana_cost", 0)), game.player.mana, game.cast_cooldown_remaining, game.cast_cooldown_total)

## ЛКМ / ПКМ squares on the action bar.
func _update_mouse_slots() -> void:
	var weapon := str(game.player.equipment.get("blade", ""))
	var left := {"key": "ЛКМ", "icon": ("icons/%s.png" % weapon) if not weapon.is_empty() and ResourceLoader.exists("res://assets/icons/%s.png" % weapon) else "icons/skill_slash.png",
		"name": str(game.weapon_profile()["name"]), "tooltip": "%s — ЛКМ, удерживать — вихрь" % str(game.weapon_profile()["name"]), "cooldown": clampf(game.attack_cooldown / (SkywardGame.SLASH_COOLDOWN * float(game.weapon_profile()["cooldown"])), 0.0, 1.0)}
	var right := {}
	if game.player.has_bow():
		var bow := str(game.player.equipment.get("blade", ""))
		var shot := game.cast_cooldown_remaining / game.cast_cooldown_total if game.cast_cooldown_total > 0.0 else 0.0
		left = {"key": "ЛКМ", "icon": "icons/%s.png" % bow, "name": "Лук", "tooltip": "Лук — ЛКМ или ПКМ, удерживать — прицельный выстрел", "cooldown": shot}
		right = {"key": "ПКМ", "icon": "icons/%s.png" % bow, "name": "Лук", "tooltip": "Лук — ПКМ, удерживать — прицельный выстрел", "cooldown": shot}
	elif game.player.has_staff() and not game.magic_unlocked():
		right = {"key": "ПКМ", "icon": "icons/apprentice_staff.png", "name": "Импульс",
			"tooltip": "Импульс · ПКМ. Отталкивает первого врага на пути. Мана не нужна.",
			"cooldown": clampf(game.cast_cooldown_remaining / IMPULSE_COOLDOWN, 0.0, 1.0)}
	elif not game.magic_unlocked():
		right = {"key": "ПКМ", "icon": "icons/skill_fireball.png", "name": "Магия", "tooltip": "Магия откроется по сюжету", "locked": "✦"}
	else:
		var spell: Dictionary = game.spell_definitions.get(game.selected_spell_id, {})
		var cost := int(spell.get("mana_cost", 0))
		right = {"key": "ПКМ", "icon": CombatSkills.icon_path(game.selected_spell_id), "name": str(spell.get("name", game.selected_spell_id)),
			"tooltip": "%s — ПКМ · %d MP · колесо мыши — сменить" % [str(spell.get("name", game.selected_spell_id)), cost],
			"cooldown": game.cast_cooldown_remaining / game.cast_cooldown_total if game.cast_cooldown_total > 0.0 else 0.0,
			"note": str(cost), "count": 0 if game.player.mana < cost else -1}
	left["tooltip"] += ". " + PERFECT_TIP
	if game.player.has_bow():
		right["tooltip"] += ". " + PERFECT_TIP
	game.hud.set_mouse_slots(left, right)

## Wheel / Tab-free spell switching: walks the spells the hero can cast.
func cycle_spell(step: int) -> void:
	if not game.magic_unlocked() or game.player.has_bow():
		return
	var known: Array = []
	for spell_id in game.spell_definitions:
		if CombatSkills.definition(str(spell_id)).is_empty() or game.skills.lock_reason(str(spell_id)).is_empty():
			known.append(str(spell_id))
	if known.size() < 2:
		return
	var at := known.find(game.selected_spell_id)
	game.select_spell(str(known[posmod(at + step, known.size())]))

func select_spell(spell_id: String) -> void:
	if not game.spell_definitions.has(spell_id):
		return
	game.selected_spell_id = spell_id
	game.hud.show_message("Магия: " + str(game.spell_definitions[spell_id].get("name", spell_id)), 1.5)
	game._update_spell_hud()

func weapon_profile() -> Dictionary:
	return SkywardGame.WEAPON_PROFILES.get(game.player.weapon_kind(), SkywardGame.WEAPON_PROFILES["sword"])

func _aim_direction() -> Vector2:
	# Headless runs (tests) have no mouse: strike where the hero faces.
	if DisplayServer.get_name() == "headless":
		return game.player.facing.normalized()
	var direction := (game.get_global_mouse_position() - game.player.global_position)
	return direction.normalized() if direction.length_squared() > 1.0 else game.player.facing

## The first moment of any full charge earns extra damage. Holding beyond
## the gold window keeps the ordinary spin or aimed shot indefinitely.
func spin_delay() -> float:
	return SkywardGame.CHARGE_TIME - 0.15 * float(game.player.talents.get("whirl_master", 0))

static func _gold_left(held: float, ready_at: float) -> float:
	if held < ready_at or held >= ready_at + PERFECT_WINDOW:
		return 0.0
	return 1.0 - (held - ready_at) / PERFECT_WINDOW

func _hide_sight() -> void:
	if is_instance_valid(_sight):
		_sight.hide()

func _update_sight() -> void:
	var bow := game._bow_holding
	var held := game._bow_held if bow else game._attack_held
	var charging := (bow or game._attack_holding) and held >= 0.11
	var counter := game.gear.riposte_left / GearEffects.RIPOSTE_WINDOW
	if game.player.health <= 0 or (not charging and counter <= 0.0):
		_hide_sight()
		return
	if not is_instance_valid(_sight):
		_sight = ChargeSight.new()
		_sight.name = "ChargeSight"
		game.player.add_child(_sight)
	var threshold := SkywardGame.AIM_TIME if bow else spin_delay()
	var progress := minf(1.0, held / threshold) if charging else 0.0
	var gold := _gold_left(held, threshold) if charging else 0.0
	var direction := game._aim_direction() if bow else Vector2.ZERO
	if bow and charging:
		game.player.facing = direction
		game.player.visual.set_direction_vector(direction)
	_sight.show_state(progress, gold, 0.0 if charging else counter, direction, 144.0 if bow else SkywardGame.SPIN_REACH)

func _attack_pressed() -> void:
	if game.player.health <= 0 or game.player.dodge_time_left > 0.0 or game._attack_holding:
		return
	game._attack_holding = true
	game._attack_held = 0.0
	game.sword_slash()

func _attack_released() -> void:
	game._attack_holding = false
	game.player.charge_rooted = false
	_hide_sight()
	if game._charging:
		game._charging = false
		sword_spin(_gold_left(game._attack_held, spin_delay()) > 0.0)
	game._attack_held = 0.0

func _update_sword(delta: float) -> void:
	_update_swing(delta)
	game.attack_cooldown = maxf(0.0, game.attack_cooldown - delta)
	game._combo_timer = maxf(0.0, game._combo_timer - delta)
	if game._combo_timer <= 0.0:
		game._combo_step = 0
	if game._attack_holding:
		if game.player.health <= 0 or game.player.dodge_time_left > 0.0 or game.player.has_bow():
			cancel_charge()
			return
		game._attack_held += delta
		if not game._charging and game._attack_held >= spin_delay():
			game._charging = true
			game.player.charge_rooted = true
			game.player.visual.play_named("charge", 30.0)
			_charge_ready()
	_update_sight()

func _charge_ready() -> void:
	GameAudio.play("ui_tick", -7.0, 0.05)
	Vfx.sparkle(game, game.player.global_position + Vector2(0, -8))

## A swing has three phases: wind-up (the blade goes back, nothing is hit
## yet), the active moment (the hit, its sound and trail land together) and
## recovery (the rest of the cooldown). `_swing` is the swing in wind-up.
const WINDUP_SLASH := 0.08
const WINDUP_HEAVY := 0.13
const WINDUP_FINISHER := 0.11
const WINDUP_SPIN := 0.1
var _swing: Dictionary = {}

func swinging() -> bool:
	return not _swing.is_empty()

## Wind-up of the current weapon's plain swing.
func windup_time() -> float:
	return WINDUP_HEAVY if game.player.weapon_kind() == "hammer" else WINDUP_SLASH

## Two-hit combo in front of the hero (towards the mouse). The blow lands
## after the wind-up (see _update_swing).
func sword_slash() -> bool:
	if game.attack_cooldown > 0.0 or game.player.health <= 0 or game.player.dodge_time_left > 0.0 or swinging():
		return false
	var direction := game._aim_direction()
	game.player.facing = direction
	game.player.visual.set_direction_vector(direction)
	var finisher := game._combo_step == 2
	var anim := "spin" if finisher else ("slash1" if game._combo_step == 0 else "slash2")
	var windup := WINDUP_FINISHER if finisher else windup_time()
	game.player.visual.play_named(anim, 0.36 if finisher else 0.28, windup)
	_swing = {"kind": "finisher" if finisher else "slash", "direction": direction, "time": windup, "reverse": game._combo_step == 1,
		"damage": game.player.get_melee_damage() + (2 if game._combo_step == 1 else 0)}
	GameAudio.play("dash", -10.0, 0.15)
	game._combo_step = (game._combo_step + 1) % (3 if game.player.has_skill("blade_dance") else 2)
	game._combo_timer = SkywardGame.COMBO_WINDOW + windup
	game.attack_cooldown = SkywardGame.SLASH_COOLDOWN * float(game.weapon_profile()["cooldown"])
	return true

## Held attack: a full circle at 1.8x damage (after a short wind-up).
func sword_spin(precise: bool = false) -> bool:
	if game.player.health <= 0 or game.player.dodge_time_left > 0.0 or swinging():
		return false
	game.player.visual.play_named("spin", 0.42, WINDUP_SPIN)
	var multiplier := 1.8 + 0.45 * float(game.player.talents.get("whirl_master", 0))
	if precise:
		multiplier *= PERFECT_MULT
	_swing = {"kind": "spin", "direction": Vector2.RIGHT, "time": WINDUP_SPIN,
		"damage": roundi(game.player.get_melee_damage() * multiplier), "precise": precise}
	game.attack_cooldown = SkywardGame.SLASH_COOLDOWN * 2.0
	return true

## Ticks the wind-up; a roll or a fall breaks the swing before it lands.
func _update_swing(delta: float) -> void:
	if _swing.is_empty():
		return
	if game.player.health <= 0 or game.player.dodge_time_left > 0.0:
		_swing = {}
		return
	_swing["time"] = float(_swing["time"]) - delta
	if float(_swing["time"]) <= 0.0:
		finish_swing()

## The active moment: the blow lands now (also used by tests to skip the
## wind-up). Returns the number of enemies hit.
func finish_swing() -> int:
	if _swing.is_empty():
		return 0
	var swing := _swing
	_swing = {}
	var origin := game.player.global_position
	var direction: Vector2 = swing["direction"]
	var damage := int(swing["damage"])
	var hits := 0
	match str(swing["kind"]):
		"spin":
			hits = game._melee_hit(origin, Vector2.RIGHT, SkywardGame.SPIN_REACH, 360.0, damage, 170.0)
			var precise := bool(swing.get("precise", false))
			Trail.new().play(game, origin, direction, SkywardGame.SPIN_REACH, 360.0, Trail.GOLD if precise else Trail.SKY, 1.7)
			GameAudio.play("gust", -4.0, 0.05)
			Vfx.burst(game, origin, [Color(1, 1, 1), Color(0.8, 0.9, 1.0)], 14, 90.0)
			if hits > 0:
				game.shake(2.5, 0.2)
			return hits
		"finisher":
			# Blade Dance: the third swing is a full circle at double damage.
			hits = game._melee_hit(origin, direction, SkywardGame.SPIN_REACH, 360.0, damage * 2, 150.0)
			Trail.new().play(game, origin, direction, SkywardGame.SPIN_REACH, -360.0, Trail.GOLD, 1.45)
		_:
			var profile := game.weapon_profile()
			var reach := SkywardGame.SLASH_REACH * float(profile["reach"])
			hits = game._melee_hit(origin, direction, reach, float(profile["arc"]), damage, float(profile["push"]))
			var arc := 0.0 if game.player.weapon_kind() == "spear" else float(profile["arc"])
			if bool(swing["reverse"]):
				arc *= -1.0
			var heavy := game.player.weapon_kind() == "hammer"
			Trail.new().play(game, origin, direction, reach, arc, Trail.GOLD if heavy else Trail.SKY, 1.45 if heavy else 1.0)
			if game.player.weapon_kind() == "hammer" and hits > 0:
				game.shake(2.0, 0.12)
				for enemy in game.last_hit_enemies:
					if is_instance_valid(enemy) and enemy.health > 0 and game.crit_rng.randf() < 0.3:
						enemy.apply_slow(0.05, 0.6)
						enemy.combat_feedback.show_reaction("ОГЛУШЁН!")
	if hits > 0:
		GameAudio.play("hit", -4.0, 0.1)
	return hits

func _living_enemies() -> Array:
	var result: Array = []
	for candidate in game.get_tree().get_nodes_in_group("enemies"):
		var enemy := candidate as SlimeEnemy
		if enemy != null and not enemy.is_queued_for_deletion() and enemy.health > 0:
			result.append(enemy)
	return result

## One sword blow: crit roll, lifesteal, knockback.
func _strike(enemy: SlimeEnemy, damage: int, push_direction: Vector2, push: float) -> void:
	var crit := game.keystones.take_sure_crit() or game.crit_rng.randf() < game.player.get_crit_chance()
	if crit:
		damage = roundi(float(damage) * game.player.get_crit_multiplier())
		Vfx.sparkle(game, enemy.global_position)
		game.gear.on_crit(enemy)
		game.keystones.on_crit(enemy)
	damage = roundi(float(damage) * game.keystones.strike_mult(enemy) * game.mastery.strike_mult(enemy, crit) * game.signature.strike_mult(enemy) * game.stars.melee_mult() * game.joint.strike_mult(enemy))
	var shaped := game.gear.modify_strike(damage)
	damage = int(shaped["damage"])
	if bool(shaped["riposte"]):
		enemy.combat_feedback.show_reaction("КОНТРАТАКА!")
		Vfx.sparkle(game, enemy.global_position)
		game.shake(3.0, 0.15)
	enemy.melee_hit = true
	enemy.take_damage(damage)
	if is_instance_valid(enemy):
		enemy.melee_hit = false
	enemy.apply_knockback(push_direction, push)
	game.last_hit_enemies.append(enemy)
	game.combos.on_strike(enemy, damage)
	game.gear.on_strike(enemy, damage)
	game.keystones.on_strike(enemy, damage)
	game.mastery.on_strike(enemy, damage)
	game.signature.on_strike(enemy, damage, crit)
	var heal := game.player.get_melee_lifesteal()
	if heal > 0 and game.player.health < game.player.max_health:
		game.player.health = mini(game.player.max_health, game.player.health + heal)
		game.player.stats_changed.emit()

## Damages enemies within reach and the arc (degrees); returns how many.
func _melee_hit(origin: Vector2, direction: Vector2, reach: float, arc: float, damage: int, push: float) -> int:
	game.last_hit_enemies.clear()
	for enemy in game._living_enemies():
		var offset: Vector2 = enemy.global_position - origin
		if offset.length() > reach + 8.0:
			continue
		if arc < 360.0 and offset.length() > 4.0 and rad_to_deg(absf(direction.angle_to(offset))) > arc * 0.5:
			continue
		if wall_between(origin, enemy.global_position):
			continue
		game._strike(enemy, damage, offset.normalized() if offset.length() > 0.1 else direction, push)
	return game.last_hit_enemies.size()

## True when a wall of a hall or a tunnel stands between two points: a blade
## does not reach through it. Only bodies marked "wall" count (world.gd).
func wall_between(from: Vector2, to: Vector2) -> bool:
	var space := game.get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(from, to, 4)
	var excluded: Array[RID] = []
	for i in 6:
		query.exclude = excluded
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return false
		var body: Object = hit.get("collider")
		if body != null and body.has_meta("wall"):
			return true
		excluded.append(hit["rid"])
	return false

## Damages enemies in a strip in front of origin (lunge, blade wave).
func _line_hit(origin: Vector2, direction: Vector2, length: float, width: float, damage: int, push: float) -> int:
	game.last_hit_enemies.clear()
	for enemy in game._living_enemies():
		var offset: Vector2 = enemy.global_position - origin
		var along := offset.dot(direction)
		if along < -6.0 or along > length:
			continue
		if absf(offset.cross(direction)) > width * 0.5 + 8.0:
			continue
		if wall_between(origin, enemy.global_position):
			continue
		game._strike(enemy, damage, direction, push)
	return game.last_hit_enemies.size()

## Short-lived white streak (lunge path, blade wave).
func _streak(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	var line := Line2D.new()
	line.points = PackedVector2Array([from, to])
	line.width = width
	line.default_color = color
	line.z_index = 30
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	game.add_child(line)
	var tween := line.create_tween()
	tween.tween_property(line, "modulate:a", 0.0, 0.25)
	tween.tween_callback(line.queue_free)

## Expanding ring for area skills and elemental bursts.
func _ring(at: Vector2, radius: float, color: Color) -> void:
	Trail.new().play_wave(game, at, radius, color)

## Puts a newly awakened spell into an empty or still-locked hotbar slot.
func _place_spell_on_hotbar(spell_id: String) -> void:
	if game.player.skill_slots.has(spell_id):
		return
	for index in game.player.skill_slots.size():
		var current := str(game.player.skill_slots[index])
		if current.is_empty() or not game.skills.lock_reason(current).is_empty():
			game.player.assign_skill(index, spell_id)
			return
	game.player.assign_skill(PlayerCharacter.SKILL_SLOT_COUNT - 1, spell_id)

## Story mode: the heroine starts with the sword; Ilara awakens her magic
## once the grove guardian falls. Free play (tests) has magic from the start.
func magic_unlocked() -> bool:
	return not game.director.story_mode() or game.director.has_flag("magic_unlocked")

func _bow_press() -> void:
	if game._bow_holding or game.cast_cooldown_remaining > 0.0 or game.player.health <= 0 or game.player.dodge_time_left > 0.0:
		return
	game._bow_holding = true
	game._bow_held = 0.0
	game.player.visual.play_named("charge", 30.0, SkywardGame.AIM_TIME)

func _update_bow(delta: float) -> void:
	if not game._bow_holding:
		return
	if not game.player.has_bow() or game.player.health <= 0 or game.player.dodge_time_left > 0.0:
		cancel_charge()
		return
	var before := game._bow_held
	game._bow_held += delta
	if before < SkywardGame.AIM_TIME and game._bow_held >= SkywardGame.AIM_TIME:
		game.player.charge_rooted = true
		_charge_ready()

func _bow_release() -> void:
	if not game._bow_holding:
		return
	if not game.player.has_bow() or game.player.health <= 0 or game.player.dodge_time_left > 0.0:
		cancel_charge()
		return
	game._bow_holding = false
	game.player.charge_rooted = false
	_hide_sight()
	var aimed := game._bow_held >= SkywardGame.AIM_TIME
	var precise := _gold_left(game._bow_held, SkywardGame.AIM_TIME) > 0.0
	game._bow_held = 0.0
	var damage := roundi(game.mastery.bow_damage(game.player.get_ranged_damage() * (2 if aimed else 1), aimed) * game.stars.melee_mult())
	var pierce := game.mastery.bow_pierce((99 if game.player.wears_base("wind_bow") else 2) if aimed else 0, aimed)
	var aim := game._aim_direction()
	if precise:
		damage = roundi(damage * PERFECT_MULT)
	var arrow := shoot_arrow(aim, damage, aimed, pierce)
	arrow.precise = precise
	game.player.play_cast(aim)
	GameAudio.play("dash", -6.0 if not aimed else -2.0, 0.2)
	game.cast_cooldown_total = SkywardGame.BOW_COOLDOWN * (1.6 if aimed else 1.0)
	game.cast_cooldown_remaining = game.cast_cooldown_total
	game._update_spell_hud()

func shoot_arrow(direction: Vector2, damage: int, aimed: bool, pierce: int = 0) -> Arrow:
	var arrow := Arrow.new()
	arrow.setup(game, direction, damage, pierce, aimed)
	game.add_child(arrow)
	arrow.global_position = game.player.global_position + direction.normalized() * 10.0
	return arrow

## A staff can repel an attacker before Ilara's lesson. This is a physical
## weapon attack, so it never unlocks elemental spells or spends mana.
func _staff_impulse() -> void:
	var hero := game.player
	if game.cast_cooldown_remaining > 0.0 or hero.health <= 0 or hero.dodge_time_left > 0.0:
		return
	var aim := game._aim_direction()
	var origin := hero.global_position
	var nearest: SlimeEnemy
	var reach := IMPULSE_REACH
	for enemy in _living_enemies():
		var offset: Vector2 = enemy.global_position - origin
		var distance := offset.dot(aim)
		if distance < 0.0 or distance > reach or absf(offset.cross(aim)) > 12.0:
			continue
		if not wall_between(origin, enemy.global_position):
			nearest = enemy
			reach = distance
	hero.play_cast(aim)
	game.last_hit_enemies.clear()
	if nearest != null:
		var damage := hero.get_melee_damage() + roundi(0.5 * hero.get_spell_bonus())
		_strike(nearest, damage, aim, 135.0)
		Vfx.sparkle(game, nearest.global_position)
	Trail.new().play(game, origin, aim, maxf(12.0, reach), 0.0, Trail.SKY, 2.6)
	game.cast_cooldown_total = IMPULSE_COOLDOWN
	game.cast_cooldown_remaining = IMPULSE_COOLDOWN
	GameAudio.play("gust", -6.0, 0.06)
	game._update_spell_hud()

func _cast_spell() -> void:
	if not game.magic_unlocked():
		if game.player.has_staff():
			_staff_impulse()
			return
		game.hud.show_message("Магия ещё спит. Пока — меч: ЛКМ, удерживать — круговой удар.", 2.5)
		return
	if game.cast_cooldown_remaining > 0.0:
		return
	var spell: Dictionary = game.spell_definitions.get(game.selected_spell_id, {})
	var mana_cost := game.mastery.mana_cost(int(spell.get("mana_cost", 8)))
	var spell_damage := roundi(game.stars.spell_mult() * game.signature.spell_damage(game.mastery.spell_damage(roundi((int(spell.get("damage", 18)) + game.player.get_spell_bonus(game.selected_spell_id)) * game.player.get_spell_power_multiplier(game.selected_spell_id)))))
	if not game.player.spend_mana(mana_cost):
		game.hud.show_message("Недостаточно маны.", 1.2)
		return
	var direction := (game.get_global_mouse_position() - game.player.global_position).normalized()
	if direction.length_squared() < 0.01:
		direction = game.player.facing
	if spell.has("form"):
		# Stage 20: a wave, a wall or an orb instead of a bolt.
		SpellForms.cast(game, game.selected_spell_id, spell, direction, spell_damage)
		game.player.play_cast(direction)
		GameAudio.play(str(spell.get("sound", {"fire": "cast_fire", "ice": "cast_ice", "lightning": "cast_lightning"}.get(str(spell.get("school", "fire")), "cast_fire"))), -4.0)
		game.cast_cooldown_total = float(spell.get("cooldown", 0.25)) * game.player.get_cooldown_multiplier()
		game.cast_cooldown_remaining = game.cast_cooldown_total
		game._update_spell_hud()
		return
	var bolt := SkywardGame.BOLT_SCENE.instantiate() as MagicBolt
	if bolt == null:
		push_error("Не удалось создать снаряд заклинания")
		return
	bolt.speed = float(spell.get("projectile_speed", 255))
	bolt.setup(direction, spell_damage)
	bolt.configure_effect(game.selected_spell_id, float(spell.get("slow_multiplier", 1.0)), float(spell.get("slow_duration", 0.0)) + game.player.get_slow_duration_bonus())
	bolt.configure_burning(int(spell.get("burn_damage", 0)) + game.player.get_burn_damage_bonus(), float(spell.get("burn_duration", 0.0)))
	bolt.chain_targets = int(spell.get("chain_targets", 0)) + game.player.get_chain_targets_bonus()
	bolt.chain_radius = float(spell.get("chain_radius", 0.0))
	bolt.chain_damage_factor = float(spell.get("chain_damage_factor", 0.65))
	if game.selected_spell_id == "fireball" and game.player.has_skill("fire_ultimate"):
		bolt.explode_radius = 48.0
	if game.selected_spell_id == "frostbolt" and game.player.has_skill("ice_ultimate"):
		bolt.pierce_left = 2
		bolt.freeze_on_hit = true
	if game.selected_spell_id == "chain_lightning" and game.player.has_skill("storm_ultimate"):
		bolt.chain_damage_factor = 1.0
	game.add_child(bolt)
	bolt.global_position = game.player.global_position + direction * 12.0
	game.player.play_cast(direction)
	GameAudio.play({"fireball": "cast_fire", "frostbolt": "cast_ice", "chain_lightning": "cast_lightning"}.get(game.selected_spell_id, "cast_fire"), -5.0)
	game.cast_cooldown_total = float(spell.get("cooldown", 0.25)) * game.player.get_cooldown_multiplier()
	game.cast_cooldown_remaining = game.cast_cooldown_total
	game._update_spell_hud()

## Sprint or a roll while charged: the charge is lost, nothing fires.
func cancel_charge() -> void:
	_hide_sight()
	_swing = {}
	var was := game._charging or game._bow_holding
	game._charging = false
	game._attack_holding = false
	game._bow_holding = false
	game._bow_held = 0.0
	game._attack_held = 0.0
	game.player.charge_rooted = false
	if was and game.player.visual != null:
		game.player.visual.stop_action()
