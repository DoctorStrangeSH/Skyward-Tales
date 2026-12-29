extends Node
class_name NpcWander

## A work round starts and ends at the original quest location. A resident
## can step away from the stall for a while or just work at a fixed bench.
var npc: WorldNpc
var points: Array = []
var game: SkywardGame
var life: VillageLife
var _wait := 2.0
var _index := 0
var rng := RandomNumberGenerator.new()
const APPEARANCE := preload("res://scripts/npc_appearance.gd")
var _appearance: APPEARANCE

func setup(owner_game: SkywardGame, villager: WorldNpc, spots: Array) -> void:
	game = owner_game
	npc = villager
	points = spots
	rng.seed = hash(villager.npc_id)
	_wait = rng.randf_range(1.0, 4.0)
	# Listen before WorldNpc spends this frame's walking distance.
	process_priority = -1

func assign(town: VillageLife, job: Dictionary) -> void:
	life = town
	if job.has("stops"):
		var post := life.work_spot(npc.npc_id)
		points = [[post.x, post.y]] + job["stops"]
	npc.walk_speed = float(job.get("speed", npc.walk_speed))
	_wait = float(job.get("start", _wait))
	_index = 0
	if _appearance == null:
		_appearance = APPEARANCE.new()
		npc.add_child(_appearance)
		_appearance.setup(npc, job, npc == life.guard)

func _process(delta: float) -> void:
	if npc == null or game.get_tree().paused:
		return
	var on_shift := life == null or life.phase == "morning" or life.phase == "day"
	if _appearance != null:
		_appearance.tick(delta, on_shift)
	if npc.asleep:
		return
	var hero := game.player.global_position
	var distance := npc.global_position.distance_to(hero)
	# At arm's length they wait for E. A little hysteresis keeps people from
	# turning back and forth when the hero stands right at the edge.
	var nearby := distance < (34.0 if npc.attending else 27.0)
	var busy := game.hud.dialogue_visible
	var greeting := npc.bubble_time > 0.0 and distance < 48.0
	npc.attend((busy and distance < 60.0) or (not npc.sleep_on_arrival and (nearby or greeting)), hero)
	if busy or npc.attending or npc.is_walking() or not on_shift or points.size() < 2:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_index = (_index + 1) % points.size()
	# Stay longer at the stall than at an errand stop.
	_wait = rng.randf_range(4.0, 7.0) if _index == 0 else rng.randf_range(1.8, 3.8)
	npc.follow_streets([SkywardGame._vec(points[_index])])
