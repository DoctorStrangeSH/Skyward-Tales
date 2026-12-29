extends PanelContainer
class_name QuestTracker

## Up to four tracked quests. Keep counts outside the wrapping title so
## progress and turn-in prompts remain visible for long names and contracts.
const Trim := preload("res://scripts/hud_trim.gd")
const MAX_ROWS := 4
var rows: VBoxContainer
var entries: Array = []
## Extra lines (village contracts), set by the game.
var extra: Array = []

func _ready() -> void:
	position = Vector2(6, 66)
	custom_minimum_size = Vector2(HudVitals.WIDTH, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101326d1")
	style.border_color = Color("deb777")
	style.border_width_left = 1
	style.set_content_margin_all(4)
	add_theme_stylebox_override("panel", style)
	rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 3)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rows)
	# Wrapped text is measured a second time after the available width settles.
	minimum_size_changed.connect(reset_size)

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
	rows.add_child(row)
	var sprite := "main_story" if entry["main"] else "side_quest"
	if complete:
		sprite = "ready_to_turn_in"
	elif entry.get("pin", false):
		sprite = "track_pin"
	elif entry.get("contract", false):
		sprite = "repeatable"
	var icon := UiStyle.icon("ui/hud/%s.png" % sprite, 14)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(icon)
	var title := UiStyle.label(str(entry["title"]), 9, color)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(title)
	if complete and not entry.get("pin", false):
		row.add_child(UiStyle.label("сдать", 9, Trim.TEAL))
	elif target > 1:
		row.add_child(UiStyle.label("%d/%d" % [progress, target], 9, color))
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
