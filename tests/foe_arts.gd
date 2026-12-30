extends SceneTree

## Verify every registered body and hunt, both damaging and evasive outcomes,
## a real guard and roll, and that hidden/paused targets are safe.
const Arts := preload("res://scripts/foe_arts.gd")
const Moves := preload("res://scripts/foe_moves.gd")
const Special := {
	"devourer": "sentinel", "abyss": "shaman", "vault_warden": "golem",
	"adit_guardian": "golem", "tower_champion": "wolf",
	"pattern_anchor": "wisp", "abyss_mirror": "sentinel",
	"storm_warden": "sentinel", "cistern_keeper": "toad",
}

class Target extends CharacterBody2D:
	var hits := 0

	func take_damage(amount: int, _source: Node) -> void:
		if amount > 0:
			hits += 1

var arena: Node2D
var target: Target

func _initialize() -> void:
	call_deferred("_run")

func _fail(reason: String) -> void:
	push_error("FOE ARTS TEST FAILED: " + reason)
	quit(1)

func _spawn(kind: String) -> SlimeEnemy:
	var enemy: SlimeEnemy = LootImp.new() if kind == "loot_imp" else SkywardGame.ENEMY_SCRIPTS[kind].new()
	arena.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.brain_state = SlimeEnemy.BrainState.CHASE
	enemy.arts.cooldown = 0.0
	return enemy

func _check(enemy: SlimeEnemy, kind: String) -> String:
	var arts := enemy.arts
	if Arts.identify(enemy) != kind or Arts.title(kind).is_empty() or Arts.hint(kind).is_empty():
		return "missing identity or counterplay"
	target.hits = 0
	target.position = Vector2(30, 0)
	if not arts.tick(0.016, target) or arts.phase != "windup" or arts.pattern.zones.is_empty():
		return "no wind-up"
	# Stand strictly inside a real first-beat zone. Some bosses leave the
	# original target point safe until their second beat.
	for zone in arts.pattern.zones:
		if zone.delay <= 0.0:
			var distance := (zone.inner + zone.radius) * 0.5 if zone.shape == "circle" else zone.reach * 0.5
			target.position = zone.centre + zone.axis * distance
			break
	arts.tick(arts.windup - 0.01, target)
	if target.hits != 0 or arts.phase != "windup":
		return "damage before the cue"
	arts.tick(0.02, target)
	if arts.phase != "strike" or target.hits != (0 if kind == "loot_imp" else 1):
		return "wrong first beat"
	if kind == "loot_imp" and enemy.position.x >= 0.0:
		return "the imp did not run away"
	if kind == "guardian":
		var gap := arts.pattern.last - Arts.FLASH
		arts.tick(Arts.FLASH - 0.01 + gap * 0.5, target)
		if arts.phase != "windup" or not is_equal_approx(arts.progress, 0.5):
			return "follow-up cue is not timed to the next beat"
	arts.tick(arts.pattern.last + 1.0, target)
	if target.hits > 1 or not arts.phase.is_empty() or arts.visible or arts.cooldown <= 0.0:
		return "overlap or recovery"
	enemy.attack_cooldown = 0.0
	arts.cooldown = 0.0
	enemy.position = Vector2.ZERO
	enemy.health = maxi(1, enemy.max_health / 3)
	target.hits = 0
	target.position = Vector2(30, 0)
	if not arts.tick(0.016, target):
		return "low-health cast"
	target.position = Vector2(0, 360)
	arts.tick(arts.windup + arts.pattern.last + 1, target)
	if target.hits != 0:
		return "the mark followed a moving target"
	return ""

func _run() -> void:
	arena = Node2D.new()
	root.add_child(arena)
	target = Target.new()
	arena.add_child(target)
	target.set_physics_process(true)
	var bestiary: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/bestiary.json"))
	var legends: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/legends.json"))["legends"]
	var tested := 0
	for kind in bestiary.keys() + legends.keys() + Special.keys():
		var base: String = legends[kind]["kind"] if legends.has(kind) else Special.get(kind, kind)
		var enemy := _spawn(base)
		if legends.has(kind):
			enemy.set_meta("legend", kind)
		elif kind in ["storm_warden", "cistern_keeper", "adit_guardian"]:
			enemy.set_meta(kind, true)
		elif Special.has(kind):
			enemy.set_meta("aspect", kind)
		var reason := _check(enemy, kind)
		enemy.free()
		if not reason.is_empty():
			return _fail("%s: %s" % [kind, reason])
		tested += 1
	if tested != Moves.MOVES.size() or bestiary.size() != SkywardGame.ENEMY_SCRIPTS.size() + 1:
		return _fail("incomplete coverage")
	# A skipped frame must not cause two hits on an overlapping shape.
	for elite in ["swift", "stone", "fierce"]:
		var foe := _spawn("slime")
		foe.elite_id = elite
		target.hits = 0
		target.position = Vector2(24, 0)
		foe.arts.tick(0.01, target)
		foe.arts.tick(2.8, target)
		if target.hits != 1 or (elite == "stone" and foe.ward_hits != 1) or (elite == "swift" and is_zero_approx(foe.position.y)):
			return _fail("elite response " + elite)
		foe.free()
	var hero := load("res://scenes/player.tscn").instantiate() as PlayerCharacter
	arena.add_child(hero)
	hero.position = Vector2(26, 0)
	var guardian := _spawn("guardian")
	var arts := guardian.arts
	for defence in ["roll", "parry", "freeze", "pause"]:
		arts.cooldown = 0.0
		guardian.attack_cooldown = 0.0
		if not arts.tick(0.01, hero):
			return _fail("cannot begin " + defence)
		match defence:
			"roll":
				hero.dodge_time_left = 0.2
			"parry":
				hero.parry_left = 0.2
			"freeze":
				guardian.apply_slow(0.1, 1.0)
			"pause":
				hero.set_physics_process(false)
		arts.tick(arts.windup + 0.01, hero)
		if hero.health != hero.max_health or (defence != "roll" and not arts.phase.is_empty()):
			return _fail("unavoidable attack " + defence)
		arts.cancel()
		hero.dodge_time_left = 0.0
		hero.parry_left = 0.0
		guardian.slow_factor = 1.0
	if get_node_count_in_group(Arts.ACTIVE_GROUP) != 0:
		return _fail("busy slots leaked")
	arena.queue_free()
	await process_frame
	print("FOE ARTS OK: %d moves, 3 elite modifiers, lock-on, one-hit limit, roll, parry, freeze and pause" % tested)
	quit(0)
