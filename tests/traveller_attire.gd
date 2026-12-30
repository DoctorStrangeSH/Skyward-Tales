extends SceneTree

## The selection mannequin has no player parent. The in-world outfit also
## follows equipment changes, even when they cross the original discipline.
const EXPECTED := {"blade": "sword", "ranger": "bow", "mystic": "staff"}
const Atlas := preload("res://scripts/traveller_atlas.gd")
const Outfits := preload("res://scripts/npc_appearance.gd")

func _initialize() -> void:
	call_deferred("_run")

func _fail(reason: String) -> void:
	push_error("TRAVELLER FAILED: " + reason)
	quit(1)

func _run() -> void:
	var preview := DirectionalSprite.new()
	root.add_child(preview)
	for gender in ["m", "f"]:
		preview.configure_chibi("hero_" + gender)
		for calling in EXPECTED:
			preview.set_calling(calling)
			if preview.attire.weapon != EXPECTED[calling] or preview.get_child_count() != 1:
				return _fail("reused preview has the wrong equipment")
			var hero := PlayerCharacter.new()
			root.add_child(hero)
			hero.set_identity("Лис", gender)
			hero.open_calling(calling)
			var visual := hero.visual
			if visual.attire.calling != calling or visual.attire.weapon != EXPECTED[calling]:
				return _fail("world and preview disagree")
			if visual.material == preview.material:
				return _fail("hit flashes must be local to one hero")
			if gender == "m" and calling == "blade":
				var atlas := Atlas.texture().get_image()
				for index in 8:
					var cell := Rect2i(Vector2i(index * Atlas.CELL.x, 0), Atlas.CELL)
					var area := atlas.get_region(cell).get_used_rect()
					var height := area.size.y * visual.scale.y
					if height < 30 or height > 33 or absi(area.end.y - Atlas.SOLE) > 2:
						return _fail("traveller size or boot contact in pose %d" % index)
				if visual.attire._drawn > 0.0:
					return _fail("the village silhouette should start unarmed")
				visual.play_named("slash1", 0.28)
				visual._process(0.10)
				if visual.attire._drawn <= 0.0:
					return _fail("sword missing during the swing")
				visual._process(1.0)
				if visual.attire._drawn > 0.0:
					return _fail("sword still in hand after combat")
			visual.set_moving(true)
			for row in 8:
				visual.set_direction_vector(Vector2.DOWN.rotated(-TAU * row / 8.0))
				visual._process(0.13)
				if visual.direction_index != row or visual.attire._row != row or visual.attire._step != visual.frame % visual.hframes:
					return _fail("turns and strides must match the atlas")
			visual.play_named("roll", 0.3)
			visual.set_moving(false)
			visual._process(0.31)
			if visual.hframes != 8 or visual.attire._running:
				return _fail("stopping during a roll must return to idle")
			visual.play_named("charge", 30.0)
			if calling != "blade" and visual.texture.resource_path.ends_with("charge.png"):
				return _fail("ranged weapon replaced by the charge sheet's sword")
			visual.set_moving(true)
			visual.stop_action()
			if visual.hframes != 9 or not visual.attire._running:
				return _fail("moving during a charge must restore the stride")
			hero.add_item("smith_hammer")
			if not hero.equip_item("smith_hammer") or visual.attire.weapon != "hammer" or visual.attire.calling != calling:
				return _fail("swapping weapons must preserve the costume")
			hero.free()
	preview.free()
	for id in ["hunter", "cartographer", "captain_raina"]:
		var visitor := Companion.new()
		visitor.npc_id = id
		if id == "captain_raina":
			visitor.look_id = "mercenary"
		root.add_child(visitor)
		if visitor._traveller == null or visitor.visual.material == null:
			return _fail("missing companion outfit for " + id)
		visitor.free()
	for id in Outfits.RESIDENTS:
		var resident := WorldNpc.new()
		resident.npc_id = id
		root.add_child(resident)
		if resident.visual == null or resident.visual.material == null or resident.marker_height < 36.0:
			return _fail("missing outfit or obscured quest marker for " + id)
		resident.free()
	print("TRAVELLER OK: scale, 6 costumes, 8 directions, sheathing, charge, roll, equipment, 3 followers and islanders")
	quit(0)
