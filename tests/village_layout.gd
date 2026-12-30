extends SceneTree

## The painted routes and physical footprints in the opening village must
## agree. Check the actual hero collider, including its offset from the feet.
func _initialize() -> void:
	call_deferred("_run")

func _fail(reason: String) -> void:
	push_error("VILLAGE LAYOUT FAILED: " + reason)
	quit(1)

func _run() -> void:
	var game: SkywardGame = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.autosave_enabled = false
	game.events.enabled = false
	var land := RegionCatalog.terrain("greenreach")
	var hero := game.player
	var feet := hero.get_node("CollisionShape2D") as CollisionShape2D
	if land.trails.size() != land.trail_widths.size() or land.trail_widths[0] < 32:
		return _fail("each route needs a width and the bridge needs a broad landing")
	for x in range(12, 961, 4):
		var at := Vector2(x, 620)
		if not game.world._near_trail([land.trails[0]], at, 1.0) or game.world.safe_village_position(at, feet) != at:
			return _fail("obstruction or bend on the west road at " + str(at))
	for i in land.props.size():
		var prop: Dictionary = land.props[i]
		var kind: String = prop.kind
		if kind not in ["village_hall", "decor_wagon", "decor_forge", "decor_stall_orange", "decor_stall_blue", "village_well"] and not kind.begins_with("village_house"):
			continue
		if prop.has("requires_state"):
			continue
		var wall: Dictionary = land.blockers[i]
		var foot := SkywardGame._vec(prop.position)
		if SkywardGame._vec(wall.center) + Vector2.DOWN * wall.size[1] / 2.0 != foot:
			return _fail("detached collision at " + kind)
		var porch := foot + Vector2.DOWN * 16
		if not game.world._near_trail(land.trails, porch, 8.0) or game.world.safe_village_position(porch, feet) != porch:
			return _fail("unreachable porch at " + kind)
	var forge_count := 0
	for child in game.world.get_children():
		if child is Sprite2D and child.texture.resource_path.ends_with("/decor_forge.png"):
			forge_count += 1
	if forge_count != 1:
		return _fail("the second smithy is a quest reward")
	for lake in [Vector2(330, 260), Vector2(1715, 235)]:
		if game.world.safe_village_position(lake, feet) != lake:
			return _fail("unchanged lakes must not trigger village migration")
	# Both sides of every inlet band stay reachable, while a snapshot
	# from before the springs opened must never put the hero in open sky.
	for band in CliffRim.COVE:
		var mid := Vector2((band.x + band.z) * 0.5, (band.y + band.w) * 0.5)
		var shore: Vector2 = game.world.safe_village_position(mid, feet)
		if shore == mid or game.world.safe_village_position(shore, feet) != shore:
			return _fail("missing inlet collision or invalid relocation")
		for path_y in [665, 943]:
			var path := Vector2(mid.x, path_y)
			if game.world.safe_village_position(path, feet) != path:
				return _fail("no access to the opposite banks at " + str(path))
	var bank := game.world.get_node("CliffRim/TwinSprings")
	if bank.get_child_count() != 2 or not (bank.get_child(0) is IslandWaterfall):
		return _fail("missing springs")
	var save := game.make_save_snapshot()
	var blocked := Vector2(920, 510)
	save.player.position = [blocked.x, blocked.y]
	if not game.restore_save_snapshot(save):
		return _fail("old village snapshot did not load")
	var safe := hero.global_position
	if safe == blocked or safe.distance_to(blocked) > 40 or safe != game.world.safe_village_position(safe, feet):
		return _fail("old save must place the hero beside the new house")
	print("VILLAGE LAYOUT OK")
	quit(0)
