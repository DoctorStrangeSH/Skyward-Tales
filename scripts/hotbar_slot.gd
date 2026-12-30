extends Control
class_name HotbarSlot

## One square of the action bar: frame, icon, key, cooldown shade, count,
## lock. Skill slots (1–4) accept a skill dragged from the hero window.

signal skill_dropped(slot_index: int, skill_id: String)

const Trim := preload("res://scripts/hud_trim.gd")
const SIZE := Vector2(28, 28)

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
var _preview := ""
var _preview_icon: Texture2D
var _preview_level := ""
const ASSIGN_TIP := "Щёлкните, чтобы открыть навыки и назначить приём"
var _empty_tip := ASSIGN_TIP

## An empty key remains a drop target. A dim icon suggests a future lesson
## without assigning the ability or making its key cast anything.
func suggest(id: String) -> void:
	if _preview == id:
		return
	_preview = id
	_preview_icon = null
	_empty_tip = ASSIGN_TIP
	if not id.is_empty():
		var skill := CombatSkills.definition(id)
		_preview_icon = UiStyle.Atlas.icon(CombatSkills.icon_path(id))
		_preview_level = "ур. %d" % skill.level
		_empty_tip = "Свободно  ·  Можно изучить «%s» (%s)\n%s" % [skill.name, _preview_level, _empty_tip]
	if empty_skill:
		tooltip_text = _empty_tip
	queue_redraw()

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
	var next_icon := UiStyle.Atlas.icon("icons/skill_dodge.png" if path == "ui/status/haste.png" else path)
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
		tooltip_text = _empty_tip
	elif skill_index >= 0:
		tooltip_text = "%s  [%s]" % [tooltip_text, key_text]
	queue_redraw()

func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return skill_index >= 0 and data is Dictionary and data.has("skill_id")

func _drop_data(_at: Vector2, data: Variant) -> void:
	skill_dropped.emit(skill_index, str(data["skill_id"]))

func _draw() -> void:
	var frame := UiStyle.Gilded.texture("lit" if _hover else "cell")
	draw_texture_rect(frame, Rect2(Vector2.ZERO, SIZE), false)
	var art := icon if not empty_skill else _preview_icon
	var center := Vector2(14, 15.5)
	if art != null:
		var unavailable := not locked.is_empty() or empty_skill
		var color := Color("eee3dd") if unavailable else Color.WHITE
		var extent := Rect2(3.5, 4, 22, 22)
		if key_text in ["ЛКМ", "ПКМ", "Q", "R"]:
			extent = Rect2(4, 6, 20.5, 20.5)
		if art is AtlasTexture:
			_draw_emblem(art, extent, color)
		else:
			draw_texture_rect(art, extent, false, color)
	elif skill_index >= 0:
		draw_line(center - Vector2(4, 0), center + Vector2(4, 0), Color("dcc594"), 1.1)
		draw_line(center - Vector2(0, 4), center + Vector2(0, 4), Color("dcc594"), 1.1)
	if cooldown > 0.0:
		var end := TAU * clampf(cooldown, 0, 1) - PI / 2.0
		draw_circle(center, 10.0, Color("190e1c98"), true, -1.0, true)
		draw_arc(center, 9.5, -PI / 2.0, end, 36, UiStyle.TITLE, 1.25, true)
		draw_circle(center + Vector2.from_angle(end) * 9.5, 1.25, Color.WHITE, true, -1.0, true)
	Trim.counter(self, Vector2(2.4, 9), 24, key_text, 9, Color.WHITE if _hover else UiStyle.TITLE)
	var corner := note if not note.is_empty() else (str(count) if count >= 0 else "")
	if empty_skill and _preview_icon != null:
		corner = _preview_level
	elif locked.begins_with("Ур. "):
		corner = locked.to_lower()
	elif not locked.is_empty():
		draw_texture_rect(Trim.art("locked"), Rect2(18, 17, 9, 10), false)
	if not corner.is_empty():
		var color := Trim.TEAL if not note.is_empty() else Color.WHITE
		Trim.counter(self, Vector2(0, 25.5), 26, corner, 8 if corner.length() > 2 else 9, color, HORIZONTAL_ALIGNMENT_RIGHT)

## Fade just the ends of the painted icon so the dark square of the
## original atlas blends into the wood. Reuse its regular mipmapped sheet
## and the same small mesh while a cooldown ticks.
var _tile: AtlasTexture
var _emblem: ArrayMesh

func _draw_emblem(tile: AtlasTexture, rect: Rect2, tint: Color) -> void:
	if _tile != tile:
		_tile = tile
		_emblem = _soft_edge(tile)
	var transform := Transform2D(0.0, rect.size, 0.0, rect.get_center())
	draw_mesh(_emblem, tile.atlas, transform, tint)

static func _soft_edge(tile: AtlasTexture) -> ArrayMesh:
	const SIDES := 24
	var points := PackedVector2Array([Vector2.ZERO])
	var uv := PackedVector2Array()
	var colors := PackedColorArray([Color.WHITE])
	var indices := PackedInt32Array()
	for i in SIDES:
		var ray := Vector2.from_angle(i * TAU / SIDES)
		var a := i * 2 + 1
		var b := (i + 1) % SIDES * 2 + 1
		points.append(ray * 0.29)
		points.append(ray * 0.50)
		colors.append(Color.WHITE)
		colors.append(Color(1, 1, 1, 0))
		indices.append_array(PackedInt32Array([0, a, b, a, a + 1, b, b, a + 1, b + 1]))
	for point in points:
		uv.append((tile.region.get_center() + point * tile.region.size) / tile.atlas.get_size())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var emblem := ArrayMesh.new()
	emblem.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return emblem
