extends PanelContainer
class_name SkillCard

## An active skill in the hero window: icon, name, cooldown/mana. Drag it
## onto a bar slot; double click puts it into the first free slot.

signal double_clicked(skill_id: String)

const Trim := preload("res://scripts/hud_trim.gd")

var skill_id: String = ""
var locked: String = ""
var _icon_path: String = ""
var _hover := false
var _on_bar := false

func setup(id: String, data: Dictionary, lock_reason: String, on_bar: bool) -> void:
	skill_id = id
	locked = lock_reason
	_on_bar = on_bar
	_icon_path = CombatSkills.icon_path(id)
	custom_minimum_size = Vector2(176, 30)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG if locked.is_empty() else Control.CURSOR_ARROW
	_restyle()
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 4)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)
	line.add_child(UiStyle.icon(_icon_path, 22, not locked.is_empty()))
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(text)
	text.add_child(Trim.label(str(data.get("name", id)), 11, UiStyle.TEXT if locked.is_empty() else UiStyle.MUTED))
	var info := ""
	if locked.begins_with("Учит"):
		# The full location remains in the details on hover.
		info = locked.get_slice(",", 0)
	elif not locked.is_empty():
		info = ("откроется на ур. " + locked.trim_prefix("Ур. ")) if locked.begins_with("Ур.") else (locked if locked.begins_with("Придёт") else locked.to_lower())
	else:
		var cooldown := float(data.get("cooldown", 0.0))
		info = "перезарядка %s с" % str(snappedf(cooldown, 0.01)).trim_suffix(".0").replace(".", ",")
		if is_zero_approx(cooldown):
			info = "заклинание"
		if int(data.get("mana", 0)) > 0:
			info += " · %d маны" % int(data.get("mana", 0))
	if _on_bar:
		info += " · на панели"
	var status := Trim.label(info, 10, UiStyle.TEAL if _on_bar else UiStyle.MUTED)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(status)
	mouse_entered.connect(func() -> void:
		_hover = true
		_restyle())
	mouse_exited.connect(func() -> void:
		_hover = false
		_restyle())

func _restyle() -> void:
	var box := UiStyle.inset(Color("22314d") if _hover else Color("121a2d"), Color("3c465e"))
	if _on_bar:
		box.border_color = UiStyle.TEAL
		box.bg_color = Color("1d414d") if _hover else Color("162f3a")
	elif _hover and locked.is_empty():
		box.border_color = UiStyle.GOLD
	add_theme_stylebox_override("panel", box)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.double_click and locked.is_empty():
		double_clicked.emit(skill_id)
		accept_event()

func _get_drag_data(_at: Vector2) -> Variant:
	if not locked.is_empty():
		return null
	if is_inside_tree() and get_viewport().gui_is_dragging():
		set_drag_preview(UiStyle.drag_preview(_icon_path))
	return {"skill_id": skill_id, "from_slot": -1}
