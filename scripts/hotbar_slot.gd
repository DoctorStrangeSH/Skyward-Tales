extends Control
class_name HotbarSlot

## One square of the action bar: frame, icon, key, cooldown shade, count,
## lock. Skill slots (1–4) accept a skill dragged from the hero window.

signal skill_dropped(slot_index: int, skill_id: String)

const Trim := preload("res://scripts/hud_trim.gd")
const SIZE := Vector2(24, 25)

var key_text: String = ""
var icon: Texture2D
var cooldown: float = 0.0
var locked: String = ""
var count: int = -1
var skill_name: String = ""
## 0..3 for skill slots (drop targets), -1 otherwise.
var skill_index: int = -1
## Shown under the count, e.g. mana cost.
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
	if path == "icons/skill_slash.png":
		path = "icons/traveler_sword.png"
	elif path == "icons/skill_fireball.png":
		path = CombatSkills.icon_path("fireball")
	var next_icon: Texture2D = WorldArt.texture(path) if not path.is_empty() and ResourceLoader.exists("res://assets/" + path) else null
	var next_cooldown := float(entry.get("cooldown", 0.0))
	var next_locked := str(entry.get("locked", ""))
	var next_count := int(entry.get("count", -1))
	var next_note := str(entry.get("note", ""))
	if next_icon == icon and is_equal_approx(next_cooldown, cooldown) and next_locked == locked and next_count == count and key_text == str(entry.get("key", "")) and next_note == note and skill_name == str(entry.get("name", "")):
		return
	icon = next_icon
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if icon != null and icon.get_width() <= 16 else CanvasItem.TEXTURE_FILTER_LINEAR
	cooldown = next_cooldown
	locked = next_locked
	count = next_count
	note = next_note
	key_text = str(entry.get("key", ""))
	skill_name = str(entry.get("name", ""))
	tooltip_text = str(entry.get("tooltip", skill_name if locked.is_empty() else "%s · %s" % [skill_name, locked]))
	if skill_index >= 0 and path.is_empty():
		tooltip_text = "Пустая ячейка · Назначьте навык в окне героя (I)"
	queue_redraw()

func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return skill_index >= 0 and data is Dictionary and data.has("skill_id")

func _drop_data(_at: Vector2, data: Variant) -> void:
	skill_dropped.emit(skill_index, str(data["skill_id"]))

func _draw() -> void:
	var unavailable := not locked.is_empty() or count == 0
	var frame := Trim.art("slot_hover" if _hover else "slot_normal")
	var tint := Color("c0b9bb") if unavailable else Color.WHITE
	draw_texture_rect(frame, Rect2(0, 0, SIZE.x, SIZE.x), false, Color.WHITE if _hover else tint)
	if icon != null:
		draw_texture_rect(icon, Rect2(3, 1, 18, 18), false, Color("dbd6e4") if unavailable else Color.WHITE)
	elif skill_index >= 0:
		draw_texture_rect(Trim.art("experience"), Rect2(4, 2, 16, 16), false, Color("f6ddc9bb"))
	if cooldown > 0.0:
		var shade_height := (SIZE.x - 4.0) * cooldown
		draw_rect(Rect2(2, SIZE.x - 2 - shade_height, SIZE.x - 4, shade_height), Trim.SHADE)
		draw_rect(Rect2(3, SIZE.x - 2 - shade_height, SIZE.x - 6, 1), Trim.TEAL)
	var font := Trim.FONT
	var key_color := Color.WHITE if _hover else UiStyle.TITLE
	draw_key(self, "Пробел" if key_text == "Пр" else key_text, key_color)
	var corner := note if not note.is_empty() else (str(count) if count >= 0 else "")
	if not locked.is_empty():
		corner = locked.trim_prefix("Ур. ") if locked.begins_with("Ур. ") else ""
		draw_texture_rect(Trim.art("locked"), Rect2(13 - 5 * corner.length(), 0, 11, 12), false)
	if not corner.is_empty():
		var width := font.get_string_size(corner, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_rect(Rect2(SIZE.x - width - 2, 0, width + 2, 10), Trim.SHADE)
		draw_string_outline(font, Vector2(0, 8), corner, HORIZONTAL_ALIGNMENT_RIGHT, SIZE.x - 1, 11, 2, Trim.INK)
		draw_string(font, Vector2(0, 8), corner, HORIZONTAL_ALIGNMENT_RIGHT, SIZE.x - 1, 11, Trim.TEAL if not note.is_empty() else Color.WHITE)

static func draw_key(item: CanvasItem, caption: String, color: Color) -> void:
	var at := Vector2(-5, SIZE.y - 2)
	var font := Trim.FONT
	var font_size := 9 if caption.length() > 2 else 10
	var width := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 2
	item.draw_rect(Rect2((SIZE.x - width) / 2.0, SIZE.y - 9, width, 9), Trim.SHADE)
	item.draw_string_outline(font, at, caption, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x + 10, font_size, 2, Trim.INK)
	item.draw_string(font, at, caption, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x + 10, font_size, color)
