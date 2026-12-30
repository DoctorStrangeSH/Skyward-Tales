extends Button
class_name InventoryItemButton

## One cell of the bag grid: the item's icon framed in its rarity colour and
## the stack size. Left click — equip / use; right click — the same; drag it
## onto an equipment slot to equip; drop a slot here to take it off.
## `summary` keeps the full text line (name ×count — description …).

signal use_requested(item_id: String)
signal compare_requested(item_id: String)
signal hovered(item_id: String)
signal unhovered
signal unequip_requested(slot: String)
## Owner's list №22: an item dropped on another moves before it.
signal reorder_requested(item_id: String, before_id: String)
signal mark_requested(item_id: String)

const CELL := Vector2(34, 34)
const RARITY_COLORS := {
	"common": Color(0.95, 0.93, 0.86),
	"uncommon": Color(0.55, 0.95, 0.55),
	"rare": Color(0.45, 0.72, 1.0),
	"epic": Color(0.82, 0.52, 1.0),
	"legendary": Color(1.0, 0.66, 0.22)
}

var item_id: String = ""
var summary: String = ""
var slot: String = ""
var can_use: bool = false
var equipped: bool = false
var quest_item: bool = false
var rarity_color := Color(0.6, 0.5, 0.4)
var _player: PlayerCharacter
var _hint: String = ""
var _drop_hot: bool = false
var _count: int = 0
const QUEST_COLOR := Color(1.0, 0.82, 0.25)

func configure(player: PlayerCharacter, id: String, fallback_names: Dictionary, fallback_descriptions: Dictionary, rarity_names: Dictionary, consumable_ids: Array) -> void:
	item_id = id
	_player = player
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = CELL
	var count: int = int(player.inventory.get(item_id, 0))
	equipped = item_id in player.equipment.values()
	var definition: Dictionary = player.get_item_definition(item_id)
	var item_name: String = InventoryItemOrder.display_name(player, item_id, fallback_names)
	var description: String = str(fallback_descriptions.get(item_id, player.get_item_description(item_id)))
	var rarity: String = str(definition.get("rarity", ""))
	var rarity_label: String = " • " + str(rarity_names.get(rarity, rarity)).to_lower() if not rarity.is_empty() else ""
	slot = player._slot_for_item(item_id)
	var can_equip: bool = not slot.is_empty()
	var can_consume: bool = consumable_ids.has(item_id) or definition.has("use")
	can_use = count > 0 and (can_equip or can_consume)
	quest_item = player.is_quest_item(item_id)
	var action_hint: String = "Предмет задания: хранится всегда, не продаётся." if quest_item else "Клик или перетащите в слот героя — надеть" if can_equip else ("Клик — использовать" if can_consume else "Материал: для ремесла или продажи.")
	summary = "%s ×%d — %s%s%s" % [item_name, count, description, rarity_label, " [НАДЕТО]" if equipped else ""]
	_count = count
	tooltip_text = (description + "\n" if not description.is_empty() else "") + action_hint
	_hint = "ЛКМ — надеть · перетащите на слот героя" if can_equip else ("ЛКМ — использовать · перетащите — переложить" if can_consume else "Перетащите, чтобы переложить")
	if not quest_item:
		_hint += " · колёсико — метка ★ / ✕"
	rarity_color = RARITY_COLORS.get(rarity, Color(0.6, 0.5, 0.4)) if not rarity.is_empty() else Color(0.55, 0.45, 0.35)
	if quest_item:
		rarity_color = QUEST_COLOR
	vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	expand_icon = false
	var icon_id: String = str(definition.get("icon", item_id))
	if ResourceLoader.exists("res://assets/icons/%s.png" % icon_id):
		icon = UiStyle.Atlas.icon("icons/%s.png" % icon_id)
	else:
		icon = WorldArt.texture("ui/hud/bag.png")
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_use else Control.CURSOR_DRAG
	UiStyle.fit_icon(self, 26)
	_apply_style()

func _apply_style() -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var tint := Color("21161e").lerp(rarity_color, 0.08)
		var edge := UiStyle.SLOT_EDGE.lerp(rarity_color, 0.8)
		var box := UiStyle.inset(tint if state != "hover" else tint.lightened(0.13), edge if state != "hover" else UiStyle.TITLE, 2)
		box.set_border_width_all(2 if state == "hover" or quest_item else 1)
		if quest_item:
			box.bg_color = box.bg_color.lerp(Color(0.35, 0.27, 0.06), 0.45)
		add_theme_stylebox_override(state, box)

func _ready() -> void:
	pressed.connect(_on_item_pressed)
	mouse_entered.connect(_on_item_hovered)
	mouse_exited.connect(func() -> void: unhovered.emit())

## The rich item card (owner's list №1).
func _make_custom_tooltip(_for_text: String) -> Object:
	if _player == null or item_id.is_empty():
		return null
	return ItemTooltip.make(_player, item_id, _hint)

func _draw() -> void:
	# Stack labels overlay the bottom corner. The Button's own text layout
	# would push icons down and change the row height of stacked items.
	if _count > 1:
		var amount := str(_count)
		var width := UiFont.font().get_string_size(amount, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFont.px(9)).x
		UiStyle.draw_key(self, size - Vector2(width + 3, 3), amount, Color.WHITE)
	if _drop_hot:
		draw_rect(Rect2(Vector2(0, 0), Vector2(3, size.y)), Color(1.0, 0.85, 0.4))
	if quest_item:
		var star := PackedVector2Array([Vector2(size.x - 8, 2), Vector2(size.x - 5, 5), Vector2(size.x - 8, 8), Vector2(size.x - 11, 5)])
		draw_colored_polygon(star, QUEST_COLOR)
	if equipped:
		draw_polyline(PackedVector2Array([Vector2(3, 5), Vector2(5, 7), Vector2(9, 3)]), UiStyle.TEAL, 1.5, true)
	# The player's marks: a gold star — kept, a grey cross — junk.
	var mark := _player.item_mark(item_id) if _player != null else ""
	if mark == "fav":
		draw_texture_rect(WorldArt.texture("ui/hud/experience.png"), Rect2(1, size.y - 12, 12, 12), false)
	elif mark == "junk":
		draw_line(Vector2(3, size.y - 9), Vector2(9, size.y - 3), Color(0.75, 0.75, 0.8), 1.5)
		draw_line(Vector2(9, size.y - 9), Vector2(3, size.y - 3), Color(0.75, 0.75, 0.8), 1.5)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_on_item_pressed()
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_MIDDLE:
		mark_requested.emit(item_id)
		accept_event()

func _on_item_pressed() -> void:
	if can_use:
		use_requested.emit(item_id)

func _on_item_hovered() -> void:
	hovered.emit(item_id)
	if not slot.is_empty():
		compare_requested.emit(item_id)

# --- Drag and drop -------------------------------------------------------------

func _get_drag_data(_at: Vector2) -> Variant:
	show_drag_preview(self)
	return {"kind": "item", "item_id": item_id, "slot": slot}

static func show_drag_preview(button: Button) -> void:
	if not button.is_inside_tree() or not button.get_viewport().gui_is_dragging():
		return
	var preview := TextureRect.new()
	preview.texture = button.icon
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.size = Vector2(32, 32)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.position = Vector2(-16, -16)
	var holder := Control.new()
	holder.add_child(preview)
	button.set_drag_preview(holder)

## A worn item dragged back onto the bag comes off; a bag item dropped here
## is moved in front of this one.
func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var hot: bool = data.get("kind", "") == "item" and str(data.get("item_id", "")) != item_id
	if hot != _drop_hot:
		_drop_hot = hot
		queue_redraw()
	return data.get("kind", "") == "slot" or hot

func _drop_data(_at: Vector2, data: Variant) -> void:
	_drop_hot = false
	queue_redraw()
	if data.get("kind", "") == "slot":
		unequip_requested.emit(str(data.get("slot", "")))
	else:
		reorder_requested.emit(str(data.get("item_id", "")), item_id)

func _notification(what: int) -> void:
	if (what == NOTIFICATION_DRAG_END or what == NOTIFICATION_MOUSE_EXIT) and _drop_hot:
		_drop_hot = false
		queue_redraw()
