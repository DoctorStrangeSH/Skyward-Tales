extends PanelContainer
class_name QuestTracker

## Up to four tracked quests. Keep counts outside the wrapping title so
## progress and turn-in prompts remain visible for long names and contracts.
signal quest_requested(id: String, main: bool)

const Trim := preload("res://scripts/hud_trim.gd")
const MAX_ROWS := 4
var rows: VBoxContainer
var entries: Array = []
## Extra lines (village contracts), set by the game.
var extra: Array = []

func _ready() -> void:
	position = Vector2(6, HudVitals.HEIGHT + 9)
	custom_minimum_size = Vector2(HudVitals.WIDTH, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxEmpty.new()
	style.set_content_margin_all(3)
	add_theme_stylebox_override("panel", style)
	rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 3)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rows)
	# Wrapped text is measured a second time after the available width settles.
	minimum_size_changed.connect(reset_size)

func _draw() -> void:
	if size.x <= 0 or size.y <= 0:
		return
	var shade := Color("100f24eb")
	var end := Color(shade, 0)
	var points := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
	draw_polygon(points, PackedColorArray([shade, Color(shade, 0.14), Color(shade, 0.14), shade]))
	for y in [0.0, size.y]:
		draw_polyline_colors(PackedVector2Array([Vector2(0, y), Vector2(size.x, y)]), PackedColorArray([Trim.GOLD, end]), 0.8)
	draw_line(Vector2.ZERO, Vector2(0, size.y), Color("af8051"), 0.8)

func refresh(quests: QuestManager) -> void:
	var data := QuestJournalPanel.build_entries(quests)
	var active: Array = (data["active"] as Array).filter(func(e: Dictionary) -> bool: return e["tracked"])
	var main := active.filter(func(e: Dictionary) -> bool: return e["main"])
	var side := active.filter(func(e: Dictionary) -> bool: return not e["main"])
	var next: Array = (main + side + extra).slice(0, MAX_ROWS)
	if str(next) == str(entries) and is_inside_tree() and get_meta("filled", false):
		return
	set_meta("filled", true)
	entries = next
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	visible = not entries.is_empty()
	for entry in entries:
		_add_row(entry)

func _add_row(entry: Dictionary) -> void:
	var target := int(entry["target"])
	var progress := int(entry["progress"])
	var complete := progress >= target
	var color := Trim.TEAL if complete else (Trim.GOLD if entry["main"] else Trim.TEXT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if entry.has("id"):
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.tooltip_text = "%s  [J]" % entry["title"]
		row.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				row.accept_event()
				quest_requested.emit(str(entry["id"]), bool(entry["main"])))
	rows.add_child(row)
	var sprite := "star" if entry["main"] else "side_quest"
	if complete:
		sprite = "ready_to_turn_in"
	elif entry.get("pin", false):
		sprite = "track_pin"
	elif entry.get("contract", false):
		sprite = "repeatable"
	var icon := UiStyle.icon("" if sprite == "star" else "ui/hud/%s.png" % sprite, 14)
	if sprite == "star":
		icon.draw.connect(_draw_star.bind(icon))
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(icon)
	var title := Trim.label(str(entry["title"]), 11, UiStyle.TITLE if entry["main"] and not complete else color)
	title.add_theme_color_override("font_outline_color", Trim.SHADE)
	title.add_theme_constant_override("outline_size", 2)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title)
	if complete and not entry.get("pin", false):
		_add_progress(row, "сдать", Trim.TEAL)
	elif target > 1:
		_add_progress(row, "%d/%d" % [progress, target], color)
	if target > 1:
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 2)
		bar.show_percentage = false
		bar.max_value = target
		bar.value = progress
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill := StyleBoxFlat.new()
		fill.bg_color = color
		var back := StyleBoxFlat.new()
		back.bg_color = Color("393951")
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", back)
		rows.add_child(bar)

func _add_progress(row: Control, text: String, color: Color) -> void:
	var count := Trim.label(text, 11, color)
	count.add_theme_color_override("font_outline_color", Trim.INK)
	count.add_theme_constant_override("outline_size", 3)
	row.add_child(count)

## Five faceted points distinguish the tracked story from pins and contracts.
func _draw_star(icon: Control) -> void:
	var center := icon.size * 0.5
	var points := PackedVector2Array()
	for i in 10:
		var radius := 7.0 if i % 2 == 0 else 3.2
		points.append(center + Vector2.UP.rotated(i * TAU / 10.0) * radius)
	icon.draw_circle(center, 7.0, Color("fdb14040"))
	icon.draw_polyline(points + PackedVector2Array([points[0]]), Color("362333"), 2.0)
	for i in 10:
		var lit := Color("ffe98e") if i % 2 else Color("ea8c25")
		icon.draw_polygon(PackedVector2Array([center, points[i], points[(i + 1) % 10]]), PackedColorArray([Color("fff6c1"), lit, lit]))
