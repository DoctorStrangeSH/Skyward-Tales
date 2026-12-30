extends SceneTree

const Art := preload("res://scripts/beast_atlas.gd")
const Moves := preload("res://scripts/foe_moves.gd")

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, why: String) -> bool:
	if not ok:
		push_error("BEAST ART: " + why)
		quit(1)
	return ok

func _run() -> void:
	var game: SkywardGame = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.autosave_enabled = false
	var seen := {}
	var regions := {}
	for group in Art.GROUPS:
		for id in Art.GROUPS[group]:
			if not _check(Moves.MOVES.has(id) and (game.bestiary_entries.has(id) or Art.SPECIAL_NAMES.has(id)), "missing lore or move for " + id):
				return
			seen[id] = true
			for i in 4:
				var picture := Art.pose(id, i)
				if not _check(picture != null and picture.get_width() > 130 and picture.get_height() > 130, "missing pose for " + id):
					return
				if picture is AtlasTexture:
					var atlas := picture as AtlasTexture
					if not _check(Rect2(Vector2.ZERO, atlas.atlas.get_size()).encloses(atlas.region), "out of bounds " + id):
						return
					var key := str(group, atlas.region)
					if not _check(not regions.has(key), "duplicate pose " + id):
						return
					regions[key] = true
	if not _check(seen.size() == 44 and Moves.MOVES.size() == seen.size(), "incomplete cast"):
		return
	var wolf := game.spawn_enemy("wolf", game.player.global_position + Vector2(30, 0))
	wolf.set_meta("legend", "dusk_wolf")
	wolf.motion._process(0.01)
	wolf.animate_strike(Vector2.RIGHT)
	wolf.motion._process(0.08)
	if not _check(wolf.motion.texture == Art.pose("dusk_wolf", 3) and wolf.motion.flip_h and wolf.combat_feedback.actor == wolf.motion, "wrong legend pose or silhouette"):
		return
	game._discover_nearby_enemies()
	if not _check(game.make_save_snapshot().world.discovered.has("dusk_wolf"), "lost legend discovery"):
		return
	var book := game.hud.bestiary_view
	game.hud.toggle_bestiary(game.bestiary_entries, seen)
	await process_frame
	for id in seen:
		book.select(id)
		if not _check(book.painting.texture == Art.portrait(id) and book._hint.text == Moves.MOVES[id][1], "wrong field guide pose or hint " + id):
			return
		book._process(1.5)
		if not _check(book.painting.texture == Art.pose(id, 2), "missing anticipation " + id):
			return
	book._show_filter(2)
	if not _check(book.entry_list.get_child_count() == Moves.BOSSES.size(), "boss filter"):
		return
	if not _check(MenuTabs.FRAME.encloses(book._book.get_global_rect()), "field guide overflow"):
		return
	game.hud.toggle_bestiary(game.bestiary_entries, seen)
	print("BEAST ART OK: 44 creatures, 176 poses, silhouettes, legends, field guide and save")
	quit(0)
