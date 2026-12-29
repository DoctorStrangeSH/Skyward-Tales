extends VBoxContainer
class_name ToastStack

## Up to three short notifications at the top of the screen. Identical
## messages refresh instead of stacking; old ones fade out.

const MAX_TOASTS := 3
const FADE_TIME := 0.35

const Trim := preload("res://scripts/hud_trim.gd")
const INSET := 11.0

var _toasts: Array[Dictionary] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_BEGIN
	add_theme_constant_override("separation", 3)

func push(text: String, duration: float = 2.5, kind: String = "info") -> void:
	if text.is_empty():
		return
	for toast in _toasts:
		if toast["text"] == text:
			toast["time"] = maxf(float(toast["time"]), duration)
			(toast["panel"] as Control).modulate.a = 1.0
			return
	while _toasts.size() >= MAX_TOASTS:
		_remove(_toasts[0])
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var accent := Trim.TEAL if kind == "tip" else Trim.GOLD
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101326ee")
	style.border_color = Color(accent, 0.78)
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.content_margin_left = INSET
	style.content_margin_right = INSET
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", style)
	panel.draw.connect(func() -> void:
		for x in [4.5, panel.size.x - 4.5]:
			Trim.jewel(panel, Vector2(x, panel.size.y * 0.5), 2.5))
	var label := UiStyle.label(text, 9, Trim.TEAL if kind == "tip" else Trim.TEXT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var max_width := size.x - INSET * 2.0
	if UiFont.font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFont.BASE).x > max_width:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(max_width, 0)
	panel.add_child(label)
	add_child(panel)
	_toasts.append({"text": text, "time": duration, "panel": panel})

func visible_texts() -> Array[String]:
	var result: Array[String] = []
	for toast in _toasts:
		result.append(str(toast["text"]))
	return result

func clear() -> void:
	for toast in _toasts.duplicate():
		_remove(toast)

func _remove(toast: Dictionary) -> void:
	_toasts.erase(toast)
	var panel: Node = toast["panel"]
	if is_instance_valid(panel):
		remove_child(panel)
		panel.queue_free()

func _process(delta: float) -> void:
	for toast in _toasts.duplicate():
		toast["time"] = float(toast["time"]) - delta
		var panel := toast["panel"] as Control
		if float(toast["time"]) <= 0.0:
			_remove(toast)
		elif float(toast["time"]) < FADE_TIME:
			panel.modulate.a = float(toast["time"]) / FADE_TIME
