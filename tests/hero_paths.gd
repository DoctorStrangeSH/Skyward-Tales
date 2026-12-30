extends SceneTree

const Calling := preload("res://scripts/calling.gd")

func _initialize() -> void:
	call_deferred("_run")

func _fail(message: String) -> void:
	push_error(message)
	quit(1)

func _run() -> void:
	for id in Calling.IDS:
		set_meta("skyward_new_hero", {"name": "Лира", "gender": "f", "calling": id})
		var game: SkywardGame = load("res://scenes/main.tscn").instantiate()
		root.add_child(game)
		game.autosave_enabled = false
		game.events.enabled = false
		game.story.skip()
		await process_frame
		var hero := game.player
		hero._grace_left = 0.0  # Fast-forward the protection after a cutscene.
		var path: Dictionary = Calling.PATHS[id]
		if hero.calling != id or hero.visual.attire.calling != id or hero.hero_gender != "f":
			return _fail("Identity and outfit must match the selected card: " + id)
		if game.magic_unlocked() or hero.learned_skills.size() != 1 or hero.skill_slots != [path.skill, "", "", ""]:
			return _fail("Opening technique, spell gate and slots: %s %s" % [id, hero.skill_slots])
		for item in path.kit:
			if item not in hero.equipment.values():
				return _fail("Not wearing " + item)
		var bag := hero.inventory.duplicate()
		hero.open_calling(id)
		if hero.inventory != bag or not game.skills.use_slot(0):
			return _fail("A unique kit and a usable first attack at level 1: " + id)
		var start := game.make_save_snapshot()
		if not game.restore_save_snapshot(start) or not game.skills.lock_reason(path.skill).is_empty():
			return _fail("The starter technique must remain usable after loading")
		if hero.choose_trait(2, id) or hero.choose_trait(1, id) or hero.pending_traits() != 0:
			return _fail("Traits require an unlocked milestone")
		if id == "blade":
			hero.level = 10
			hero.health = 30
			hero.choose_trait(10, "blade")
			if not hero.start_guard():
				return _fail("A swordsman can parry with the starter shield")
			hero.take_damage(15)
			if hero.health != 30 + roundi(0.06 * hero.max_health):
				return _fail("Perfect parry should heal the swordsman")
		elif id == "mystic":
			hero.level = 10
			hero.choose_trait(10, "mystic")
			hero.mana = 5
			hero.health = 60
			hero.take_damage(20 + hero.get_armor())
			if hero.mana != 0 or hero.health != 45:
				return _fail("Star shield should offset one quarter of the blow")
		else:
			hero.add_experience(hero.experience_to_next)
			if hero.level != 2 or hero.pending_traits() != 1:
				return _fail("Level two opens the first row")
			game._handle_key(KEY_T)
			var panel := game.hud.skills_view
			panel.show_group("path")
			await process_frame
			await process_frame
			if panel.trait_buttons.size() != 12 or not panel.trait_buttons["4/blade"].disabled:
				return _fail("All twelve path choices and their level locks")
			if not MenuTabs.FRAME.encloses(panel.get_global_rect()):
				return _fail("Path choices fit within the menu")
			var damage := hero.get_ranged_damage()
			panel.trait_buttons["2/ranger"].pressed.emit()
			if hero.get_ranged_damage() != damage + 2 or hero.pending_traits() > 0:
				return _fail("Clicking a path trait changes the character")
			panel.trait_buttons["2/mystic"].pressed.emit()
			if hero.get_ranged_damage() != damage or SkillTree.available_points(hero) != 1:
				return _fail("Replacing a trait removes its effect and preserves talent points")
			hero.level = 10
			game.keystones._offer_clock = 0.0
			game.keystones._process(0.2)
			if game.hud.dialogue_visible:
				return _fail("Key talents must wait until the menu closes")
			var armor := hero.get_armor()
			var crit := hero.get_crit_chance()
			hero.choose_trait(4, "blade")
			hero.choose_trait(7, "ranger")
			hero.choose_trait(10, "ranger")
			if hero.get_armor() != armor + 2 or not is_equal_approx(hero.get_crit_chance(), crit + 0.06):
				return _fail("Effects of mixed disciplines")
			var multiplier := hero.get_physical_multiplier()
			if not hero.start_dodge() or not is_equal_approx(hero.get_physical_multiplier(), multiplier * 1.2):
				return _fail("Rolling activates tailwind")
			var snapshot := game.make_save_snapshot()
			hero.choose_trait(10, "blade")
			if hero.buff_value("roll_power") > 0.0:
				return _fail("Changing traits should clear temporary damage bonuses")
			game.start_ng_plus({"player": snapshot.player})
			if hero.calling != id or not hero.has_trait(10, id) or hero.pending_traits() > 0 or hero.inventory != bag:
				return _fail("New game plus must carry the path and avoid duplicating gear")
			snapshot.player.erase("calling")
			snapshot.player.erase("signature_skill")
			snapshot.player.erase("path_choices")
			game.story.skip()
			if not game.restore_save_snapshot(snapshot) or hero.equipment.blade != "hunting_bow" or hero.inventory != bag:
				return _fail("Legacy inventory must stay intact")
			if hero.signature_skill != "" or hero.pending_traits() != 4 or not hero.knows("snare"):
				return _fail("Legacy heroes keep learned skills and get their unspent choices")
		game.queue_free()
		await process_frame
	if Calling.restored_choices({"2": "unknown", "4": "blade", "7": "mystic", "10": null}, 4) != {"4": "blade"}:
		return _fail("Malformed and future choices must not apply")
	print("HERO PATHS OK: kits, first skills, level choices, respec, milestones, saves and NG+")
	quit()
