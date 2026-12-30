extends SceneTree

## Exercise the book and its shortcuts at logical viewport coordinates.
func _initialize() -> void:
	call_deferred("_run")

func _fail(reason: String) -> void:
	push_error("ATLAS HUD FAILED: " + reason)
	quit(1)

func _click(control: Control, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var point := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	await process_frame
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.position = point
		click.global_position = point
		click.button_index = button
		click.pressed = pressed
		root.push_input(click, true)
		await process_frame
	await process_frame

func _run() -> void:
	var game: SkywardGame = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.autosave_enabled = false
	game.events.enabled = false
	var hud := game.hud
	var bag := hud.inventory_view
	var hero := game.player
	hero.set_identity("Арина Звездоносная", "f")
	hero.open_calling("ranger")
	hero.level = 4
	hero.add_item("health_potion", 2)
	hero.add_item("leather_armor")
	hero.gold = 123456
	hero.health = 10
	game._refresh_hud()
	hud.update_hotbar(game.skills.hotbar_entries())
	for i in 4:
		await process_frame
	if not hud.action_bar.xp_label.text.contains("черт"):
		return _fail("pending traits")
	hud._set_portrait("sprites/portraits/hero_f.png")
	if hud.dialogue_portrait.texture != hud.vitals.portrait:
		return _fail("story portrait")
	await _click(hud.action_bar.slots[5])
	if hero.health <= 10 or hero.inventory.get("health_potion") != 1:
		return _fail("clicking Q uses exactly one potion")
	await _click(hud.vitals)
	if not hud.inventory_open or not bag._level.text.contains("Следопыт"):
		return _fail("clicking the portrait opens the hero window")
	if bag._portrait.region != hud.vitals.portrait.region or bag._sprite.attire.weapon != "bow":
		return _fail("the hero, portrait and weapon agree")
	if not MenuTabs.FRAME.encloses(bag.get_rect()) or hud.menu_tabs.size.x > MenuTabs.FRAME.size.x:
		return _fail("book fits with long names and six-digit gold")
	await _click(bag._swap)
	if bag._portrait_rect.visible or not bag._sprite.is_visible_in_tree():
		return _fail("animated field preview")
	await _click(bag.item_list.get_child(0), MOUSE_BUTTON_MIDDLE)
	await _click(bag.favorites)
	if bag._shown.size() != 1 or hero.item_mark(bag._shown[0]) != "fav":
		return _fail("favourites filter")
	bag.close_requested.emit()
	await process_frame
	await process_frame
	await _click(hud.action_bar.slots[1])
	if not hud.inventory_open or bag.tab != "skills":
		return _fail("an empty slot opens the skill page")
	var signature: SkillCard = bag.skills_view.skill_rows[hero.signature_skill]
	if signature.get_index() != 0:
		return _fail("equipped skill appears first")
	bag.skills_view.talents_requested.emit()
	if not hud.skills_visible or hud.inventory_open or game.attack_cooldown > 0.0:
		return _fail("switch from skills to talents without a world attack")
	print("ATLAS HUD OK: portrait, quick actions, field preview, favourites, skills")
	quit(0)
