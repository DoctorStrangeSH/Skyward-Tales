extends Node
class_name VillageLife

## Daily life in the village (data/routines.json):
##   morning — villagers leave their homes and go to work;
##   day     — rounds between workplaces and errands, with breaks for callers;
##   evening — they gather on the square and swap rumors in speech bubbles;
##   night   — indoors asleep ("z z" over the door, still answer a knock);
##             a guard walks the lamps instead.
## Villagers greet the hero passing by. Rumors follow the world: a rescued
## caravan, a legend roaming somewhere, open rifts.

const PATH := "res://data/routines.json"
const NPC_SCRIPT := preload("res://scripts/npc.gd")

var game: SkywardGame
var data: Dictionary = {}
## Этап 24: "" — the home village (Ясный Край); else a key of
## routines.json → "settlements" (the Haven) with its own routines.
var settlement_key: String = ""
var phase: String = ""
var guard: WorldNpc
var rng := RandomNumberGenerator.new()
var _chatter_clock: float = 3.0
var _greeted: Dictionary = {}
var _patrol_index: int = 0
var _clock: float = 0.0
var _last_greet: float = -999.0
var _residents: Array[WorldNpc] = []
var _last_speaker := ""
var _watch_wait := 0.0

func _ready() -> void:
	rng.randomize()
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file != null:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if parsed is Dictionary:
			data = parsed if settlement_key.is_empty() else (parsed.get("settlements", {}).get(settlement_key, {}) as Dictionary)

func region() -> String:
	return str(data.get("region", "greenreach"))

static func phase_at(t: float) -> String:
	if t >= 0.84 or t < 0.25:
		return "night"
	if t < 0.34:
		return "morning"
	if t < 0.72:
		return "day"
	return "evening"

func phase_now() -> String:
	return phase_at(game.day_night.time)

func villagers() -> Array:
	var result: Array = []
	var routines: Dictionary = data.get("npcs", {})
	for node in game.get_children():
		if node is WorldNpc and not node.is_companion and not node.is_queued_for_deletion() and routines.has(node.npc_id):
			result.append(node)
	return result

func work_spot(npc_id: String) -> Vector2:
	for npc in RegionCatalog.get_region(region()).get("npcs", []):
		if str(npc.get("id", "")) == npc_id:
			return SkywardGame._vec(npc.get("position"))
	return Vector2.ZERO

func spot(npc_id: String, for_phase: String) -> Vector2:
	var routine: Dictionary = data.get("npcs", {}).get(npc_id, {})
	match for_phase:
		"evening":
			if not settlement_key.is_empty():
				return SkywardGame._vec(routine.get("evening", [0, 0]))
			# A fair day: everyone dances around the ribbon pole (stage 20).
			if game.fair != null and VillageFair.is_fair_day(game.day_night.day):
				return game.fair.evening_spot(data.get("npcs", {}).keys().find(npc_id))
			# With a tavern, evenings move to its door.
			if game.settlement.building_level(VillageBuildings.TAVERN) >= 1:
				var door := SkywardGame._vec(game.settlement.building_info(VillageBuildings.TAVERN).get("position")) + Vector2(0, 34)
				var keys: Array = data.get("npcs", {}).keys()
				var slot := keys.find(npc_id)
				return door + Vector2(-56 + slot * 26, 6 + (slot % 2) * 10)
			return SkywardGame._vec(routine.get("evening", [0, 0]))
		"night":
			return SkywardGame._vec(routine.get("home", [0, 0]))
	return work_spot(npc_id)

## Prefer the town's main lane for long trips between districts. WorldNpc
## plans each leg on the walkable mesh, including the last few steps.
func route(from: Vector2, to: Vector2) -> Array:
	var lane := float(data.get("lane_y", 630))
	if absf(from.y - to.y) < 20.0 or absf(from.x - to.x) < 70.0:
		return [to]
	return [Vector2(from.x, lane), Vector2(to.x, lane), to]

func _assign(npc: WorldNpc, job: Dictionary) -> void:
	# The Haven already gives some residents a walk in regions.json.
	# Reuse it instead of creating two competing movement controllers.
	var walker: NpcWander
	for child in npc.get_children():
		if child is NpcWander:
			walker = child
			break
	if walker == null:
		walker = NpcWander.new()
		walker.setup(game, npc, [])
		npc.add_child(walker)
	walker.assign(self, job)

## Called when the village is (re)built: everyone is where they should be.
func on_region_ready() -> void:
	phase = ""
	_greeted.clear()
	_residents.clear()
	_chatter_clock = 2.5
	_last_greet = -999.0
	if is_instance_valid(guard):
		guard.queue_free()
	guard = null
	if game.current_region != region():
		return
	phase = phase_now()
	var jobs: Dictionary = data.get("jobs", {})
	for node in game.get_children():
		if not node is WorldNpc or node.is_companion or node.is_queued_for_deletion():
			continue
		if jobs.has(node.npc_id) or data["npcs"].has(node.npc_id):
			_residents.append(node)
			_assign(node, jobs.get(node.npc_id, {}))
	_place_all(false)

func _process(delta: float) -> void:
	if game == null or game.day_night == null or game.current_region != region() or get_tree().paused or game.hud.dialogue_visible:
		return
	_clock += delta
	var now := phase_now()
	if now != phase:
		phase = now
		_place_all(true)
	_update_guard()
	if is_instance_valid(guard) and not guard.is_walking():
		_watch_wait = maxf(0.0, _watch_wait - delta)
	_greet()
	_chatter(delta)

func _place_all(walk: bool) -> void:
	for npc in _residents:
		# A recruit may already have left their post for the hero's party.
		if not is_instance_valid(npc) or npc.is_queued_for_deletion():
			continue
		var has_home: bool = data["npcs"].has(npc.npc_id)
		var target := spot(npc.npc_id, phase) if has_home else work_spot(npc.npc_id)
		if target == Vector2.ZERO:
			continue
		var sleep := has_home and phase == "night"
		npc.say("", 0.0)
		if walk:
			npc.follow_streets(route(npc.global_position, target), sleep)
		else:
			npc.stop_walking()
			npc.global_position = target
			npc.set_asleep(sleep)
	_update_guard()

func _update_guard() -> void:
	var on_duty := phase == "night"
	var alive := guard != null and is_instance_valid(guard) and not guard.is_queued_for_deletion()
	if on_duty and not alive:
		var info: Dictionary = data.get("guard", {})
		var patrol: Array = info.get("patrol", [])
		if patrol.is_empty():
			return
		guard = NPC_SCRIPT.new() as WorldNpc
		guard.npc_id = str(info.get("id", "guard"))
		guard.look_id = "guard"
		guard.display_name = str(info.get("name", "Стражник"))
		guard.outfit_color = Color(0.4, 0.45, 0.6)
		guard.walk_speed = 26.0
		game.add_child(guard)
		guard.global_position = SkywardGame._vec(patrol[0])
		_assign(guard, {"item": "resin_torch", "sprite": info.get("sprite", "guard")})
		_watch_wait = 0.0
		guard.interacted.connect(func(_source: Node2D) -> void: _guard_talk())
		_patrol_index = 0
	elif not on_duty and alive:
		guard.queue_free()
		guard = null
		return
	if on_duty and guard != null and not guard.is_walking() and _watch_wait <= 0.0:
		var patrol: Array = data.get("guard", {}).get("patrol", [])
		_patrol_index = (_patrol_index + 1) % patrol.size()
		guard.follow_streets([SkywardGame._vec(patrol[_patrol_index])])
		_watch_wait = rng.randf_range(0.8, 1.8)

func _guard_talk() -> void:
	var lines: Array = data.get("guard_lines", ["Всё спокойно."])
	var line := StoryText.format(str(lines[rng.randi_range(0, lines.size() - 1)]))
	if rng.randf() < 0.5:
		line = rumor()
	game._show_dialogue(guard.display_name if guard != null else "Стражник", line)

## Rumors that follow the world, mixed with the everyday ones.
func rumor() -> String:
	var lines: Array = (data.get("rumors", []) as Array).duplicate()
	var live: Array = []
	if not settlement_key.is_empty():
		return StoryText.format(str(lines[rng.randi_range(0, lines.size() - 1)])) if not lines.is_empty() else ""
	if game.world_state.has("trade_route"):
		live.append("Караван дошёл целым! У Брана теперь заморские товары, да ещё со скидкой.")
	if game.world_state.has("caravan_lost"):
		live.append("Слыхали? Караван разграбили по дороге. Бран поднял цены…")
	for legend_id in game.legends.data:
		if not game.legends.defeated.has(legend_id):
			var info: Dictionary = game.legends.data[legend_id]
			live.append("Говорят, по ночам в землях «%s» бродит %s. Огромный, светится!" % [RegionCatalog.display_name(str(info.get("region", ""))), str(info.get("name", ""))])
			break
	var mine_news := game.mine.rumor()
	if not mine_news.is_empty():
		live.append(mine_news)
	if game.borin.upgraded():
		live.append("Видал новую кузницу Борина? Говорят, он теперь куёт из небесного металла!")
	if not game.epilogue.open_rift_regions().is_empty():
		live.append("Над землями снова трещит небо — разломы Узора. Сорен места себе не находит.")
	# Fresh news comes up more often.
	if not live.is_empty() and rng.randf() < 0.6:
		return StoryText.format(str(live[rng.randi_range(0, live.size() - 1)]))
	return StoryText.format(str(lines[rng.randi_range(0, lines.size() - 1)])) if not lines.is_empty() else ""

func _chatter(delta: float) -> void:
	if phase == "night":
		return
	_chatter_clock -= delta
	if _chatter_clock > 0.0:
		return
	var evening := phase == "evening"
	var idle: Array[WorldNpc] = []
	var jobs: Dictionary = data.get("jobs", {})
	for resident in _residents:
		if not is_instance_valid(resident) or resident.is_queued_for_deletion() or resident.is_walking() or resident.attending:
			continue
		if evening:
			if data["npcs"].has(resident.npc_id):
				idle.append(resident)
		elif jobs.get(resident.npc_id, {}).has("lines") and resident.global_position.distance_to(game.player.global_position) < 245:
			idle.append(resident)
	if idle.is_empty():
		_chatter_clock = 1.0
		return
	_chatter_clock = rng.randf_range(5.5, 8.0) if evening else rng.randf_range(8.5, 14.0)
	if idle.size() > 1:
		idle = idle.filter(func(n: WorldNpc) -> bool: return n.npc_id != _last_speaker)
	var speaker: WorldNpc = idle[rng.randi_range(0, idle.size() - 1)]
	_last_speaker = speaker.npc_id
	if evening:
		for listener in idle:
			if listener != speaker and listener.visual != null:
				listener.visual.set_direction_vector(speaker.global_position - listener.global_position)
		speaker.say(rumor(), 5.0)
	else:
		var lines: Array = jobs[speaker.npc_id]["lines"]
		speaker.say(StoryText.format(str(lines[rng.randi_range(0, lines.size() - 1)])), 3.2)

func _greet() -> void:
	var hero := game.player.global_position
	var lines: Array = data.get("greetings", {}).get(phase, [])
	# One greeting at a time, not a chorus.
	if lines.is_empty() or _clock - _last_greet < 6.0:
		return
	for npc in [guard] if phase == "night" else _residents:
		if not is_instance_valid(npc) or npc.is_queued_for_deletion() or npc.asleep or not npc.bubble_text.is_empty():
			continue
		if npc.global_position.distance_to(hero) > 46.0:
			continue
		var last := float(_greeted.get(npc.npc_id, -999.0))
		var now := _clock
		if now - last < 90.0:
			continue
		_greeted[npc.npc_id] = now
		_last_greet = now
		_chatter_clock = maxf(4.0, _chatter_clock)
		npc.say(StoryText.format(str(lines[rng.randi_range(0, lines.size() - 1)])), 3.0)
		return
