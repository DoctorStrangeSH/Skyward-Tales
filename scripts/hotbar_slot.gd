extends Control
class_name HotbarSlot

## One square of the action bar: frame, icon, key, cooldown shade, count,
## lock. Skill slots (1–4) accept a skill dragged from the hero window.

signal skill_dropped(slot_index: int, skill_id: String)

const Trim := preload("res://scripts/hud_trim.gd")
const SIZE := Vector2(24, 28)

var key_text: String = ""
var icon: Texture2D
var empty_skill := false
var cooldown: float = 0.0
var locked: String = ""
var count: int = -1
var skill_name: String = ""
## 0..3 for skill slots (drop targets), -1 otherwise.
var skill_index: int = -1
## An additional corner value, e.g. mana cost.
var note: String = ""
var _hover := false

func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_entered.connect(func() -> void:
		_hover = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		queue_redraw())

func apply(entry: Dictionary) -> void:
	var path := str(entry.get("icon", ""))
	var next_icon := UiStyle.Atlas.icon(path)
	var next_cooldown := float(entry.get("cooldown", 0.0))
	var next_locked := str(entry.get("locked", ""))
	var next_count := int(entry.get("count", -1))
	var next_note := str(entry.get("note", ""))
	if next_icon == icon and is_equal_approx(next_cooldown, cooldown) and next_locked == locked and next_count == count and key_text == str(entry.get("key", "")) and next_note == note and skill_name == str(entry.get("name", "")):
		return
	icon = next_icon
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if icon != null and icon.get_width() <= 16 else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cooldown = next_cooldown
	locked = next_locked
	count = next_count
	note = next_note
	key_text = str(entry.get("key", ""))
	skill_name = str(entry.get("name", ""))
	tooltip_text = str(entry.get("tooltip", skill_name if locked.is_empty() else "%s · %s" % [skill_name, locked]))
	empty_skill = skill_index >= 0 and path.is_empty()
	if empty_skill:
		tooltip_text = "Щёлкните, чтобы открыть навыки и назначить приём"
	elif skill_index >= 0:
		tooltip_text = "%s  [%s]" % [tooltip_text, key_text]
	queue_redraw()

func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return skill_index >= 0 and data is Dictionary and data.has("skill_id")

func _drop_data(_at: Vector2, data: Variant) -> void:
	skill_dropped.emit(skill_index, str(data["skill_id"]))

func _draw() -> void:
	var unavailable := not locked.is_empty() or count == 0
	var edge := UiStyle.SLOT_EDGE if unavailable else Color("947550")
	var tint := Color("172643") if not _hover else Color("165066")
	var frame := Rect2(Vector2(0, 0), SIZE)
	draw_rect(frame, Trim.INK)
	draw_rect(frame.grow(-1), tint)
	draw_rect(frame, Trim.TEAL if _hover else edge, false, 1)
	draw_rect(Rect2(1, 19, SIZE.x - 2, SIZE.y - 20), Trim.INK)
	if icon != null:
		var color := Color("8792a9") if unavailable else Color.WHITE
		draw_texture_rect(icon, Rect2(3, 1, 18, 18), false, color)
	elif skill_index >= 0:
		draw_texture_rect(Trim.art("experience"), Rect2(4, 2, 16, 16), false, Color("9bb9e18c"))
	if cooldown > 0.0:
		var shade_height := 18.0 * clampf(cooldown, 0, 1)
		draw_rect(Rect2(1, 19 - shade_height, SIZE.x - 2, shade_height), Trim.SHADE)
		draw_rect(Rect2(1, 19 - shade_height, SIZE.x - 2, 1), Trim.TEAL)
	draw_key(self, "Пробел" if key_text == "Пр" else key_text, Color.WHITE if _hover else UiStyle.TITLE)
	var corner := note if not note.is_empty() else (str(count) if count >= 0 else "")
	if not locked.is_empty():
		corner = locked.trim_prefix("Ур. ") if locked.begins_with("Ур. ") else ""
		draw_texture_rect(Trim.art("locked"), Rect2(1, 1, 9, 10), false)
	if not corner.is_empty():
		var at := Vector2(-1, 9)
		var font := Trim.FONT
		draw_string_outline(font, at, corner, HORIZONTAL_ALIGNMENT_RIGHT, SIZE.x, 11, 3, Trim.INK)
		draw_string(font, at, corner, HORIZONTAL_ALIGNMENT_RIGHT, SIZE.x, 11, Trim.TEAL if not note.is_empty() else Color.WHITE)

static func draw_key(item: CanvasItem, caption: String, color: Color) -> void:
	var at := Vector2(-3, SIZE.y - 2)
	var font_size := 8 if caption.length() > 3 else 10
	item.draw_string_outline(Trim.FONT, at, caption, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x + 6, font_size, 1, Trim.INK)
	item.draw_string(Trim.FONT, at, caption, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x + 6, font_size, color)
