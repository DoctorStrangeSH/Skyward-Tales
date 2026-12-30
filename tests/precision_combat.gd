extends SceneTree

## The clock visible above the hero must award the same bonus as the hit.
func _initialize() -> void:
	call_deferred("_run")

func _fail(reason: String) -> void:
	push_error("PRECISION TEST FAILED: " + reason)
	quit(1)

func _button(game: SkywardGame, action: String, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	game.input_handler._input(event)

func _foe(game: SkywardGame, distance: float) -> SlimeEnemy:
	var enemy := game.spawn_enemy("wolf", game.player.global_position + Vector2.RIGHT * distance)
	enemy.set_physics_process(false)
	enemy.max_health = 9999
	enemy.health = 9999
	return enemy

func _shot(game: SkywardGame, hold: float) -> Arrow:
	game.cast_cooldown_remaining = 0.0
	_button(game, "cast_spell", true)
	game._update_bow(hold)
	game._update_sword(0.0)
	_button(game, "cast_spell", false)
	for child in game.get_children():
		if child is Arrow and not child.is_queued_for_deletion():
			return child
	return null

func _run() -> void:
	var game: SkywardGame = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.autosave_enabled = false
	game.events.enabled = false
	for node in game._living_enemies():
		node.queue_free()
	await process_frame
	var hero := game.player
	hero.global_position = Vector2(1500, 900)
	hero.facing = Vector2.RIGHT
	hero.set_physics_process(false)
	var far := _foe(game, 74)
	var near := _foe(game, 28)
	_button(game, "attack", true)
	_button(game, "attack", false)
	game._update_sword(0.2)
	if near.health == near.max_health or game._charging or game._attack_holding:
		return _fail("releasing before the wind-up must still land the first slash")

	game.attack_cooldown = 0.0
	_button(game, "attack", true)
	game._update_sword(game.combat.spin_delay() + 0.08)
	var sight := hero.get_node_or_null("ChargeSight") as Node2D
	if sight == null or not sight.visible or not hero.charge_rooted:
		return _fail("charged spin cue")
	_button(game, "attack", false)
	if not game.combat._swing.get("precise", false) or hero.charge_rooted or sight.visible:
		return _fail("gold spin must clear the charge")
	var precise := int(game.combat._swing["damage"])
	game.combat.finish_swing()
	game.attack_cooldown = 0.0
	game._attack_pressed()
	game._update_sword(game.combat.spin_delay() + HeroCombat.PERFECT_WINDOW + 0.01)
	game._attack_released()
	if game.combat._swing.get("precise", true) or int(game.combat._swing["damage"]) >= precise:
		return _fail("late spin keeps normal damage")
	game.combat.finish_swing()

	hero.add_item("wooden_shield")
	hero.equip_item("wooden_shield")
	hero.start_guard()
	hero.take_damage(10, near)
	hero.end_guard()
	game._update_sword(0.0)
	if not sight.visible or game.gear.riposte_left <= 0.0:
		return _fail("the counter cue appears after parrying")
	game._strike(near, 10, Vector2.RIGHT, 0)
	game._update_sword(0.0)
	if sight.visible or game.gear.riposte_left > 0.0:
		return _fail("the counter cue clears after the first strike")

	hero.add_item("hunting_bow")
	hero.equip_item("hunting_bow")
	var late := _shot(game, 1.0)
	if late == null or not late.aimed or late.precise:
		return _fail("late aimed shot")
	var base := late.damage
	late.queue_free()
	var golden := _shot(game, SkywardGame.AIM_TIME + 0.05)
	if golden == null or not golden.precise or golden.damage != roundi(base * HeroCombat.PERFECT_MULT):
		return _fail("precise aimed shot")
	golden.queue_free()
	var quick := _shot(game, 0.0)
	if quick == null or quick.aimed or quick.precise:
		return _fail("quick shot")
	var before := near.health
	quick._physics_process(0.24)
	if near.health >= before or far.health < far.max_health:
		return _fail("a quick arrow must hit only the first foe along the segment")
	game.cast_cooldown_remaining = 0.0
	_button(game, "attack", true)
	game._update_bow(0.65)
	_button(game, "cast_spell", true)
	_button(game, "cast_spell", false)
	if not game._bow_holding:
		return _fail("releasing the other button must not interrupt aim")
	game._handle_key(KEY_SPACE)
	_button(game, "attack", false)
	if hero.charge_rooted or game._bow_holding or game.cast_cooldown_remaining > 0.0:
		return _fail("a roll must cancel the shot")
	hero.dodge_time_left = 0.0

	hero.add_item("apprentice_staff")
	hero.equip_item("apprentice_staff")
	game.quests.states["main_prologue"]["started"] = true
	var mana := hero.mana
	before = near.health
	game._cast_spell()
	if near.health >= before or far.health < far.max_health or hero.mana != mana or game.magic_unlocked():
		return _fail("staff impulse must repel one foe without awakening spells")
	before = near.health
	game._cast_spell()
	if near.health != before:
		return _fail("impulse cooldown")
	game.cast_cooldown_remaining = 0.0
	game.director.set_flag("magic_unlocked")
	game._cast_spell()
	if hero.mana >= mana:
		return _fail("spells replace impulse after the story unlock")
	print("PRECISION OK: taps, spins, counters, bow timing, sweep, dodge, staff and awakening")
	quit(0)
