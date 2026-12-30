extends SceneTree

## Exercise live movement on both baked maps. Advance the routine clocks
## directly instead of waiting for a real 30-minute day.
var game: SkywardGame

func _initialize() -> void:
	call_deferred("_run")

func _fail(reason: String) -> void:
	push_error("NPC ROUNDS FAILED: " + reason)
	quit(1)

func _people() -> Array[WorldNpc]:
	var residents: Array[WorldNpc] = []
	for node in game.get_children():
		if node is WorldNpc and not node.is_queued_for_deletion() and not node.is_companion:
			residents.append(node)
	return residents

func _walk(npc: WorldNpc, delta: float) -> void:
	for child in npc.get_children():
		if child is NpcWander:
			child._process(delta)
	npc._process(delta)

func _sync_map() -> bool:
	# Loading a town can consume several physics ticks in a single frame on
	# a busy runner. Wait for the new region, not just a fixed tick count.
	for i in 120:
		await process_frame
		await physics_frame
		var map := game.world.get_world_2d().navigation_map
		if NavigationServer2D.map_get_iteration_id(map) > 0 and NavigationServer2D.map_get_closest_point_owner(map, game.player.global_position) == game.world.navigation.get_rid():
			return true
	return false

func _rounds(life: VillageLife) -> bool:
	var residents := _people()
	var moved: Dictionary = {}
	var stopped: Dictionary = {}
	var walls: Array = game.world.get("_wall_rects")
	game.player.global_position = Vector2(102, 470)
	life.on_region_ready()
	for phase in [0.5, 0.75, 0.9]:
		game.day_night.time = phase
		life._process(0.1)
		for frame in 440:
			life._process(0.1)
			for npc in residents:
				var previous := npc.global_position
				_walk(npc, 0.1)
				if previous.distance_to(npc.global_position) > npc.walk_speed * 0.1 + 0.01:
					_fail("%s teleported on a work round" % npc.npc_id)
					return false
				if previous == npc.global_position:
					if phase == 0.5 and moved.has(npc.npc_id):
						stopped[npc.npc_id] = true
					continue
				for wall: Rect2 in walls:
					if wall.has_point(npc.global_position):
						_fail("%s crossed a solid at %s" % [npc.npc_id, npc.global_position])
						return false
				if phase == 0.5:
					moved[npc.npc_id] = true
		if phase == 0.5 and stopped.size() < 5:
			_fail("daytime work rounds and rest stops: %s" % str(stopped.keys()))
			return false
		for npc in life.villagers():
			if phase == 0.75 and npc.global_position.distance_to(life.spot(npc.npc_id, "evening")) > 7.0:
				_fail("%s missed the evening gathering" % npc.npc_id)
				return false
			if phase == 0.9 and (not npc.asleep or npc.is_walking() or npc.global_position.distance_to(life.spot(npc.npc_id, "night")) > 7.0):
				_fail("%s did not stay asleep at the right door" % npc.npc_id)
				return false
	return true

func _run() -> void:
	for view in [Vector2(640, 360), Vector2(640, 464), Vector2(854, 360)]:
		var chart := Rect2(Vector2(view.x - WorldMinimap.HUD_SIZE.x - 4, 8), WorldMinimap.HUD_SIZE)
		for foot in [Vector2(466, 122), Vector2(view.x - 36, 76), Vector2(15, 110)]:
			for zoom in [1.0, 1.5]:
				var bubble := WorldNpc.speech_box(foot, view, Vector2(126, 26), 44.0, zoom)
				bubble.position += foot
				if chart.intersects(bubble.grow(2)) or not Rect2(Vector2.ZERO, view).encloses(bubble):
					return _fail("map or viewport clips a villager's line")
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.autosave_enabled = false
	game.events.enabled = false
	game.day_night.paused = true
	if not await _sync_map():
		return _fail("Greenreach navigation did not finish loading")
	var elder := game.elder
	var post := elder.global_position
	for step in 33:
		_walk(elder, 0.1)
	if not elder.is_walking() or post.distance_to(elder.global_position) < 10:
		return _fail("the elder should make his rounds")
	var meeting := elder.global_position
	game.player.global_position = meeting + Vector2(18, 0)
	_walk(elder, 0.1)
	if game._find_nearest_interactable() != elder or not elder.attending or elder.visual.direction_index != 2:
		return _fail("a passing villager turns to the player and waits within E range")
	game._try_interact()
	for i in 30:
		_walk(elder, 0.1)
	if not game.hud.dialogue_visible or elder.global_position != meeting or game.quest_nav._live_npc("elder", post) != meeting:
		return _fail("dialogue and the live quest pin stay on the moving NPC")
	game.hud.close_dialogue()
	game.player.global_position = Vector2(190, 620)
	_walk(elder, 0.25)
	if elder.global_position == meeting:
		return _fail("walking resumes after the player leaves")
	if not _rounds(game.village):
		return
	game.day_night.time = 0.5
	game._set_region("haven", Vector2(830, 420), false)
	if not await _sync_map():
		return _fail("Haven navigation did not finish loading")
	if not _rounds(game.haven_life):
		return
	print("NPC ROUNDS OK: both towns, work, navigation, dialogue, dusk and sleep")
	quit()
