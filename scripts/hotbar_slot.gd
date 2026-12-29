extends Control
class_name HotbarSlot

## One square of the action bar: frame, icon, key, cooldown shade, count,
## lock. Skill slots (1–4) accept a skill dragged from the hero window.

signal skill_dropped(slot_index: int, skill_id: String)

const Trim := preload("res://scripts/hud_trim.gd")
const SIZE := Vector2(26, 36)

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
	var tint := Color("958fa0") if unavailable else Color("ebdace")
	draw_texture_rect(frame, Rect2(0, 0, 26, 26), false, Color.WHITE if _hover else tint)
	if icon != null:
		draw_texture_rect(icon, Rect2(3, 3, 20, 20), false, Color("aaa4b1") if unavailable else Color.WHITE)
	elif skill_index >= 0:
		draw_texture_rect(Trim.art("experience"), Rect2(5, 5, 16, 16), false, Color("c6d6ff66"))
	if cooldown > 0.0:
		var shade_height := 22.0 * cooldown
		draw_rect(Rect2(2, 24 - shade_height, 22, shade_height), Trim.SHADE)
		draw_rect(Rect2(3, 24 - shade_height, 20, 1), Trim.TEAL)
	var font := UiFont.font()
	var key_color := Trim.TEXT if _hover else (Color("beb1a1") if unavailable else Trim.GOLD)
	if key_text == "Пр":
		# The dodge slot is flanked by two dividers, leaving room for the key.
		draw_string(font, Vector2(-5, 35), "Пробел", HORIZONTAL_ALIGNMENT_CENTER, SIZE.x + 10, UiFont.BASE, key_color)
	else:
		draw_string(font, Vector2(0, 35), key_text, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, UiFont.BASE, key_color)
	var corner := note if not note.is_empty() else (str(count) if count >= 0 else "")
	if not locked.is_empty():
		corner = locked.trim_prefix("Ур. ") if locked.begins_with("Ур. ") else ""
		draw_texture_rect(Trim.art("locked"), Rect2(15 - 6 * corner.length(), 14, 11, 12), false)
	if not corner.is_empty():
		draw_string_outline(font, Vector2(0, 24), corner, HORIZONTAL_ALIGNMENT_RIGHT, 25, UiFont.BASE, 3, Trim.INK)
		draw_string(font, Vector2(0, 24), corner, HORIZONTAL_ALIGNMENT_RIGHT, 25, UiFont.BASE, Trim.TEAL if not note.is_empty() else Trim.TEXT)
