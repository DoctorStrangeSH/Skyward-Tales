extends SceneTree

## Toasts never overlap or duplicate, one-time tips respect settings,
## the pause menu has controls/settings pages, no permanent key hint.

func _initialize() -> void:
	call_deferred("_run")

func _verify(ok: bool, reason: String) -> bool:
	if not ok:
		push_error("HUD NOTIFICATIONS TEST FAILED: " + reason)
		quit(1)
		return false
	return true

func _run() -> void:
	GameSettings.reload()
	GameSettings.set_bool("hints", true)
	GameSettings.reset_tips()
	var game: SkywardGame = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.autosave_enabled = false
	var hud := game.hud
	hud.toasts.clear()

	for i in range(5):
		hud.show_message("Сообщение %d" % i, 2.0)
	if not _verify(hud.toasts.visible_texts().size() == 3, "at most three toasts at once"):
		return
	if not _verify(hud.toasts.visible_texts()[2] == "Сообщение 4" and hud.message_label.text == "Сообщение 4", "newest message is kept and mirrored to message_label"):
		return
	hud.show_message("Сообщение 4", 2.0)
	if not _verify(hud.toasts.visible_texts().size() == 3, "identical message refreshes instead of stacking"):
		return

	hud.toasts.clear()
	hud.show_tip("test_tip", "Совет: проверка")
	hud.show_tip("test_tip", "Совет: проверка")
	if not _verify(hud.toasts.visible_texts().count("Совет: проверка") == 1, "tip shows once"):
		return
	hud.toasts.clear()
	hud.show_tip("test_tip", "Совет: проверка")
	if not _verify(hud.toasts.visible_texts().is_empty(), "seen tip never returns"):
		return
	GameSettings.set_bool("hints", false)
	hud.show_tip("another_tip", "Совет: другой")
	if not _verify(hud.toasts.visible_texts().is_empty(), "tips can be switched off"):
		return
	GameSettings.set_bool("hints", true)

	# Toasts fade away on their own.
	hud.toasts.clear()
	hud.show_message("Исчезну", 0.1)
	for _i in range(20):
		await process_frame
	if not _verify(hud.toasts.visible_texts().is_empty(), "toasts expire: " + str(hud.toasts.visible_texts())):
		return

	# Long localized text stays in the space between the two HUD corners.
	hud.show_message("Получено новое задание. Вернитесь в Зелёные Пределы и поговорите со старейшиной Элианом.", 5.0)
	hud.show_title_card("Хранилище Узора · Глубина бездны · Средний уровень", 5.0)
	for _i in range(4):
		await process_frame
	var notice := (hud.toasts.get_child(0) as Control).get_global_rect()
	if not _verify(not notice.intersects(hud.vitals.get_global_rect()) and not notice.intersects(hud.minimap.get_global_rect()), "wrapped notice fits between vitals and map"):
		return
	var banner := hud.title_card.get_global_rect()
	if not _verify(is_equal_approx(banner.get_center().x, 320.0) and banner.end.y < 155 and not banner.intersects(hud.minimap.get_global_rect()), "long chapter title fits above player"):
		return
	# Simultaneous buff timers and combo count share the space below the map.
	hud.buff_bar.set_buffs({"power": {"label": "Усиление", "time": 25.0}})
	hud.set_streak(12, 0.75)
	if not _verify(not hud.streak_label.get_global_rect().intersects(hud.buff_bar.get_global_rect()), "streak does not cover effects"):
		return
	hud.set_streak(0, 0.0)
	hud.buff_bar.set_buffs({})
	hud.toasts.clear()

	# No permanent key hint when nothing is nearby.
	game.player.global_position = Vector2(700, 700)
	for _i in range(3):
		await process_frame
	if not _verify(hud.prompt_label.text.is_empty(), "no idle controls hint"):
		return

	# Pause menu pages.
	hud._set_paused(true)
	var pause := hud.pause_view
	if not _verify(pause.main_page.visible and not pause.controls_page.visible, "pause opens on the main page"):
		return
	pause.show_page(pause.controls_page)
	if not _verify(pause.controls_page.visible and not pause.main_page.visible, "controls page opens"):
		return
	pause.damage_toggle.button_pressed = false
	if not _verify(not GameSettings.damage_numbers_enabled(), "damage number toggle is saved"):
		return
	GameSettings.reload()
	if not _verify(not GameSettings.damage_numbers_enabled(), "settings persist on disk"):
		return
	GameSettings.set_bool("damage_numbers", true)
	hud._set_paused(false)
	hud._set_paused(true)
	if not _verify(pause.main_page.visible, "reopening pause returns to the main page"):
		return
	hud._set_paused(false)
	# All six shortcuts switch tabs in the same window that Tab recalls.
	var bar := hud.action_bar
	var frame := bar.get_global_rect()
	if not _verify(frame.size.x <= 380 and frame.size.y <= 48 and absf(frame.get_center().x - 320) <= 1, "compact, centred hotbar"):
		return
	if not _verify(hud.vitals.size.x <= 158 and hud.vitals.size.y <= 41 and hud.minimap.size.y <= 94, "compact HUD corners"):
		return
	for id in ["hero", "journal", "map", "talents", "craft", "bestiary"]:
		var shortcut := bar.shortcut_buttons.get(id) as Button
		if not _verify(shortcut != null and frame.encloses(shortcut.get_global_rect()), "shortcut fits on action bar: " + id):
			return
		shortcut.pressed.emit()
		await process_frame
		if not _verify(game.input_handler.current_tab() == id and not bar.is_visible_in_tree(), "shortcut opens tab: " + id):
			return
		game.input_handler.close_tabs()
		await process_frame
		if not _verify(bar.is_visible_in_tree() and not paused, "return to play after tab: " + id):
			return
	(bar.menu_buttons["hero"] as Button).pressed.emit()
	if not _verify(game.input_handler.current_tab() == "bestiary", "Tab button recalls last shortcut"):
		return
	game.input_handler.close_tabs()
	print("HUD NOTIFICATIONS OK: toast stack, tips, settings, pause pages, book shortcuts")
	quit(0)
