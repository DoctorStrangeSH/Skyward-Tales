extends SceneTree

## The status ribbon follows one live encounter, not nearby trash mobs
## or a second game being restored in the same scene tree.
func _initialize() -> void:
	call_deferred("_run")

func _fail(reason: String) -> void:
	push_error("BOSS HUD FAILED: " + reason)
	quit(1)

func _run() -> void:
	var game: SkywardGame = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.autosave_enabled = false
	game.events.enabled = false
	var hud := game.hud
	var ribbon := hud.boss_hud
	var hero := game.player
	game.hero_camera().reset_smoothing()
	var enemy := game.spawn_enemy("slime", hero.global_position + Vector2(30, 0))
	enemy.set_physics_process(false)
	ribbon.track(hero, 0.3)
	if ribbon.visible:
		return _fail("ordinary enemies do not occupy the ribbon")
	var boss := game.spawn_enemy("guardian", hero.global_position + Vector2(90, 0))
	boss.set_physics_process(false)
	ribbon.track(hero, 0.3)
	if not ribbon.visible or ribbon.target != boss or ribbon._title.is_empty():
		return _fail("boss title and target")
	var rect := ribbon.get_global_rect()
	if rect.intersects(hud.vitals.get_global_rect()) or rect.intersects(hud.minimap.get_global_rect()):
		return _fail("boss fits between the HUD corners")
	boss.take_damage(roundi(boss.max_health * 0.6))
	ribbon.track(hero, 0.05)
	if ribbon._hp != boss.health or ribbon._trace <= 0.4 or ribbon._state != "Ярость":
		return _fail("hit trace and rage")
	boss.invulnerable = true
	ribbon.track(hero, 0.1)
	if ribbon._state != "Щит":
		return _fail("invulnerability trumps rage")
	boss.arts.kind = "guardian"
	boss.arts.phase = "windup"
	boss.arts.progress = 0.65
	ribbon.track(hero, 0.05)
	if ribbon.attack_title.is_empty():
		return _fail("windup cue")
	boss.arts.cancel()
	ribbon.track(hero, 0.05)
	if not ribbon.attack_title.is_empty():
		return _fail("cancelled windup")
	boss.queue_free()
	await process_frame
	ribbon.track(hero, 0.3)
	if ribbon.visible:
		return _fail("target removed")
	enemy.set_meta("legend", "slime_king")
	ribbon.track(hero, 0.3)
	if not ribbon.visible or ribbon.target != enemy or ribbon._kind != "slime_king":
		return _fail("legendary variant")
	var other := game.spawn_enemy("guardian", hero.global_position + Vector2(18, 0))
	other.set_physics_process(false)
	ribbon.track(hero, 0.3)
	if ribbon.target != enemy or not enemy.combat_feedback.on_ribbon or other.combat_feedback.on_ribbon:
		return _fail("closer boss stole existing target")
	enemy.queue_free()
	await process_frame
	await process_frame
	ribbon.track(hero, 0.3)
	if not ribbon.visible or ribbon.target != other or ribbon._kind == "slime_king":
		return _fail("switch to remaining boss")
	game.input_handler.open_tab("hero")
	await process_frame
	await process_frame
	if ribbon.is_visible_in_tree():
		return _fail("hidden behind journal")
	game.input_handler.close_tabs()
	other.global_position += Vector2(660, 0)
	ribbon.track(hero, 0.3)
	if ribbon.visible or other.combat_feedback.on_ribbon:
		return _fail("out of range")
	print("BOSS HUD OK: targeting, rage, shields, legends, windup, multiple targets, menu and retreat")
	quit(0)
