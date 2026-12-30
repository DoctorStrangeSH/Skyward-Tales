extends SceneTree

## The title menu, modal transitions and illustrated prologue are exercised
## together. Like the save cycle suite, run with an isolated user directory.

func _initialize() -> void:
	call_deferred("_run")

func _fail(reason: String) -> void:
	push_error("PRESENTATION FAILED: " + reason)
	quit(1)

func _button(parent: Control, text: String) -> Button:
	for node in parent.find_children("*", "Button", true, false):
		if node.text == text and node.is_visible_in_tree():
			return node
	return null

func _settle() -> void:
	for frame in 5:
		await process_frame

func _run() -> void:
	# The interaction selects the first occupied slot. Never operate on a
	# player's manual save or autosave, even if the test slot itself is free.
	for slot in range(1, SaveSystem.SLOTS + 1):
		var existing := SaveSystem.slot_path(slot)
		if FileAccess.file_exists(existing) or FileAccess.file_exists(SaveSystem.autosave_path_for(existing)):
			return _fail("use an isolated user directory")
	var path := SaveSystem.slot_path(3)
	var old_save := {
		"player": {"hero_name": "Арина", "hero_gender": "f", "inventory": {}, "equipment": {}},
		"world": {"loot": [], "enemies": [], "herbs": [], "story_flags": {"ending_restore": true}},
		"quest": {"states": {}},
	}
	if not SaveSystem.save_snapshot(old_save, path):
		return _fail("cannot prepare the third slot")
	var menu: TitleMenu = load("res://scenes/title_menu.tscn").instantiate()
	root.add_child(menu)
	await _settle()
	var screen := Rect2(Vector2.ZERO, Vector2(640, 360))
	if not menu.continue_button.visible or not menu._next_circle.visible or not screen.encloses(menu.menu_column.get_global_rect()):
		return _fail("all six menu entries should fit with a completed save")
	_button(menu.menu_column, "Новая игра").pressed.emit()
	await _settle()
	if not screen.encloses(menu.slots_frame.get_global_rect()):
		return _fail("the slot picker fits")
	_button(menu.slots_box, "Перезаписать").pressed.emit()
	_button(menu.slots_box, "Точно?").pressed.emit()
	await _settle()
	var creation := menu.creation
	if not creation.is_visible_in_tree() or not screen.encloses(creation.get_global_rect()):
		return _fail("creation fits")
	for id in ["m", "f"]:
		creation.select_gender(id)
		var idle := creation.preview
		if idle.chibi_id != "hero_" + id or idle.vframes != 8 or idle.hframes != int(idle.chibi_anims.idle):
			return _fail("preview should use the hero's complete eight-way idle sheet")
		var first := idle.frame
		for i in 12:
			idle._process(0.18)
			if idle.frame < 0 or idle.frame >= idle.hframes or (i == 0 and idle.frame == first):
				return _fail("animated idle frame outside the selected direction")
	creation.cancelled.emit()
	if SaveSystem.slot_summary(3).get("gender", "") != "f":
		return _fail("cancelling an overwrite must keep the original save")
	menu._show_slots("load")
	_button(menu.slots_box, "Удалить").pressed.emit()
	_button(menu.slots_box, "Удалить?").pressed.emit()
	menu._back_to_menu()
	if menu.continue_button.visible or menu._next_circle.visible:
		return _fail("the main menu refreshes after deleting the last save")
	menu._show_settings()
	await _settle()
	if not screen.encloses(menu.settings_frame.get_global_rect()):
		return _fail("settings fit")
	menu.queue_free()
	await process_frame

	set_meta("skyward_new_hero", {"name": "Арина", "gender": "f"})
	var game: SkywardGame = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.autosave_enabled = false
	game.day_night.paused = true
	var time := game.day_night.time
	await _settle()
	if not is_instance_valid(game.story._illustration) or game.day_night.story_night != 1.0 or game.day_night.is_night():
		return _fail("night art without changing game time")
	game.story.skip()
	await create_timer(1.8).timeout
	if is_instance_valid(game.story._illustration) or game.day_night.story_night > 0.0 or game.day_night.time != time:
		return _fail("return to normal lighting after skipping")
	game._on_merchant_interacted(null)
	await _settle()
	if not screen.encloses(game.hud.dialogue_panel.get_rect()) or game.hud.dialogue_portrait.texture.get_width() < 200:
		return _fail("merchant dialogue and portrait")
	if not game.hud._conversation.get_v_scroll_bar().visible:
		return _fail("scroll long lists instead of clipping the choices")
	print("PRESENTATION OK")
	quit(0)
