extends Control
class_name WorldMinimap

## Minimap. `follow` (HUD): a window over the region's real thumbnail
## (assets/world/<region>_mini.png, 1/3 scale, shown at 1/6) centred on the hero, sky
## beyond the island's rim. Otherwise (M map) the whole region fitted in.
## Icons: quest givers (! / ?), exits, chests, sky stones, fishing spots,
## workshops, quest items, enemies (elites, bosses) and the hero's heading.

signal open_map_requested

const WORLD_SIZE := Vector2(1280.0, 864.0)
const THUMB_SCALE := 6.0
const HUD_SIZE := Vector2(148, 92)
const AREA := Rect2(5, 17, 138, 70)
const Trim := preload("res://scripts/hud_trim.gd")

var region_id: String = "greenreach"
var hero_position: Vector2 = GameSaveState.DEFAULT_PLAYER_POSITION
var facing := Vector2.DOWN
var known_landmarks: Dictionary = {}
## Live icons this frame: {"kind", "position": Vector2, "label"?}.
var live: Array = []
var follow: bool = true
## Day progress 0..1 (DayNight.time) and whether the sky is seen here.
var day_time: float = -1.0
## The season in lands that live by the calendar ("" elsewhere).
var season_label: String = ""
var _thumb: Texture2D
var _thumb_region: String = ""
var _clock: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The detailed thumbnail is shown smaller than it is: smooth it.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if follow:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = "Карта мира  [M]"
		custom_minimum_size = HUD_SIZE
		size = HUD_SIZE
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if follow and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		open_map_requested.emit()

func update_map(new_region: String, position: Vector2, landmarks: Dictionary) -> void:
	region_id = new_region
	hero_position = position
	known_landmarks = landmarks
	queue_redraw()

func set_live(markers: Array, heading: Vector2) -> void:
	live = markers
	if heading.length() > 0.1:
		facing = heading.normalized()
	queue_redraw()

func _process(delta: float) -> void:
	_clock += delta

func _world_size() -> Vector2:
	var value: Variant = RegionCatalog.terrain(region_id).get("size", [WORLD_SIZE.x, WORLD_SIZE.y])
	return Vector2(float(value[0]), float(value[1]))

func _area() -> Rect2:
	return AREA if follow else Rect2(Vector2.ZERO, size)

## Pixels per world unit in the current mode.
func _scale() -> float:
	if follow:
		return 1.0 / THUMB_SCALE
	var world := _world_size()
	return minf(size.x / world.x, size.y / world.y)

func _origin() -> Vector2:
	var area := _area()
	if follow:
		return area.get_center() - hero_position * _scale()
	var world := _world_size() * _scale()
	return area.position + (area.size - world) * 0.5

func _map_point(point: Vector2) -> Vector2:
	return _origin() + point * _scale()

func _texture() -> Texture2D:
	if _thumb_region != region_id:
		_thumb_region = region_id
		var path := "world/%s_mini.png" % region_id
		_thumb = WorldArt.texture(path) if ResourceLoader.exists("res://assets/" + path) else null
	return _thumb

func _draw() -> void:
	var area := _area()
	var style := RegionCatalog.style(region_id)
	var cave := RegionCatalog.is_underground(style)
	if follow:
		Trim.frame(self, Rect2(Vector2.ZERO, HUD_SIZE))
		Trim.crest(self, Vector2(HUD_SIZE.x * 0.5, 1.0), 35)
		_draw_region_banner()
	# At 1280×720 every pixel in the HD thumbnail maps to one screen pixel.
	# Align the texture to the display so movement keeps the ground sharp.
	var world_rect := Rect2(_origin(), _world_size() * _scale())
	if follow:
		var scale_factor := get_screen_transform().get_scale()
		world_rect.position = (world_rect.position * scale_factor).round() / scale_factor
	var sky_visible := not cave and not world_rect.encloses(area)
	if cave:
		draw_rect(area, Color("201b2b"))
	elif not follow:
		draw_texture_rect(WorldOverview.SKY, area, false, Color("8898bd"))
	elif sky_visible:
		_draw_horizon(area, style)
		if region_id == "greenreach":
			_draw_shores(area, world_rect)
	var texture := _texture()
	if texture != null:
		_draw_clipped(texture, world_rect, area)
	elif world_rect.intersects(area):
		draw_rect(world_rect.intersection(area), RegionCatalog.map_color(region_id))
	if follow and sky_visible and region_id == "greenreach":
		_draw_bridges(area, world_rect)
	elif not follow and sky_visible and world_rect.intersects(area):
		draw_rect(world_rect.intersection(area.grow(1)), Color("4d3d33e6"), false, 1.0)
	var arrows: Array = []
	for marker in _all_markers():
		var at := _map_point(marker["position"])
		var kind: String = marker["kind"]
		if not area.grow(-2).has_point(at):
			if kind in ["goal_main", "goal_gate"]:
				arrows.append([at, QuestColors.GOLD, 1.4])
			elif kind in ["goal_side", "ready", "quest"]:
				arrows.append([at, QuestColors.GOLD if bool(marker.get("main", false)) else QuestColors.BLUE, 1.0])
			elif kind in ["gate", "treasure", "rift"] and follow:
				arrows.append([at, Color(0.95, 0.95, 0.8, 0.8), 0.85])
			continue
		_draw_marker(kind, at, str(marker.get("label", "")), bool(marker.get("main", false)))
	# Closely aligned exits share a pointer. Story and quest arrows win.
	var tips := PackedVector2Array()
	arrows.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	for arrow in arrows:
		_draw_edge_arrow(area, arrow[0], arrow[1], arrow[2], tips)
	_draw_hero(_map_point(hero_position))
	if not follow:
		draw_rect(area, Color("a18156"), false, 1.0)
	if follow:
		draw_rect(area.grow(-1), Color("0d0e2570"), false, 2.0)
		draw_rect(area.grow(0.5), Color("b88650"), false, 0.8)
		for point in [area.position, area.end, Vector2(area.end.x, area.position.y), Vector2(area.position.x, area.end.y)]:
			draw_circle(point, 1.55, Color("532731"), true, -1, true)
			draw_circle(point - Vector2(.2, .28), 1.07, UiStyle.TITLE, true, -1, true)

func _draw_clipped(texture: Texture2D, destination: Rect2, clip: Rect2, tint: Color = Color.WHITE) -> void:
	var visible := destination.intersection(clip)
	if visible.has_area():
		var factor := texture.get_size() / destination.size
		var source := Rect2((visible.position - destination.position) * factor, visible.size * factor)
		draw_texture_rect_region(texture, visible, source, tint)

func _draw_horizon(area: Rect2, style: String) -> void:
	var night := style in ["night", "marsh", "rift"] or day_time >= 0.8 or (day_time >= 0 and day_time < 0.22)
	var sky := Color("334575") if night else Color("348acf")
	if style == "ash":
		sky = Color("583933")
	var light := sky.lightened(0.42)
	var corners := PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])
	draw_polygon(corners, PackedColorArray([sky, sky, light, light]))
	var clouds := Color("bccaff80") if night else Color("ffffffd8")
	var drift := 4.0 * sin(_clock * 0.15)
	for side in [area.position.x, area.end.x - 62]:
		for y in [area.position.y + 3, area.end.y - 28]:
			_draw_clipped(WorldOverview.MIST, Rect2(side - 7 + drift, y, 76, 35), area, clouds)
	if style not in SkyParallax.NO_ISLANDS:
		var tint := Color("94a8d7") if night else Color.WHITE
		_draw_clipped(WorldOverview.CASTLE, Rect2(area.position + Vector2(4, 2), Vector2(23, 26)), area, tint)
		_draw_clipped(WorldOverview.MILL, Rect2(area.end - Vector2(26, 26), Vector2(22, 25)), area, tint)

## Draw only the visible stretch of the cliffs, underneath the thumbnail.
func _draw_shores(area: Rect2, world: Rect2) -> void:
	for side in [world.position.x, world.end.x]:
		if side < area.position.x or side > area.end.x:
			continue
		var pillar := WorldArt.texture("world_hd/cliffs/cliff_pillar.png")
		var first := maxi(0, floori((area.position.y - world.position.y - 20) / 9.0))
		for i in range(first, first + 12):
			var y := world.position.y + i * 9.0
			if y > world.end.y:
				break
			var radius := 5.2 + sin(i * 2.4) * 1.4
			_draw_clipped(pillar, Rect2(side - radius, y, radius * 2, 20), area)

## Match the horizontal gates placed by CliffRim.
func _draw_bridges(area: Rect2, world: Rect2) -> void:
	var size_x := _world_size().x
	var bridge := WorldArt.texture("world_hd/cliffs/wide_rope_bridge.png")
	for gate in RegionCatalog.get_region(region_id).get("gates", []):
		var pos: Array = gate["position"]
		var west := float(pos[0]) < 80
		if not west and float(pos[0]) < size_x - 80:
			continue
		var start := Vector2(-328 if west else size_x - 12, float(pos[1]) - 70)
		_draw_clipped(bridge, Rect2(world.position + start * _scale(), Vector2(342, 111) * _scale()), area)

func _draw_region_banner() -> void:
	var title := RegionCatalog.display_name(region_id)
	var level := "ур. %d" % RegionCatalog.level(region_id)
	var right := HUD_SIZE.x - 22
	var level_width := Trim.FONT.get_string_size(level, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var season_width := Trim.FONT.get_string_size(season_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	if season_width > 0:
		draw_string(Trim.FONT, Vector2(0, 13), season_label, HORIZONTAL_ALIGNMENT_RIGHT, right, 10, Trim.TEAL)
		right -= season_width + 5
	draw_string(Trim.FONT, Vector2(0, 13), level, HORIZONTAL_ALIGNMENT_RIGHT, right, 10, UiStyle.TITLE)
	var available := right - level_width - 14
	var title_size := 11
	while title_size > 8 and Trim.FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > available:
		title_size -= 1
	draw_string(Trim.FONT, Vector2(9, 13), title, HORIZONTAL_ALIGNMENT_LEFT, available, title_size, UiStyle.TITLE)
	var dial := Vector2(HUD_SIZE.x - 13, 10)
	draw_circle(dial, 6, Color("201936"), true, -1.0, true)
	draw_circle(dial, 6, Color("b89668"), false, 0.6, true)
	_draw_sky_clock(dial)

## Discovered landmarks (saved) and live icons together.
func _all_markers() -> Array:
	var result: Array = []
	for id in known_landmarks:
		var data: Dictionary = known_landmarks[id]
		var coordinates: Array = data.get("position", [])
		if coordinates.size() != 2:
			continue
		var kind := str(data.get("kind", ""))
		if kind in ["npc", "gate", "chest"]:
			continue  # live icons carry the current state
		result.append({"kind": kind, "position": Vector2(float(coordinates[0]), float(coordinates[1]))})
	result.append_array(live)
	return result

func _draw_marker(kind: String, at: Vector2, label: String, main: bool = false) -> void:
	var font := UiFont.font()
	var pulse := 0.5 + 0.5 * sin(_clock * 5.0)
	match kind:
		"npc":
			draw_circle(at, 2.3, Trim.SHADE)
			draw_circle(at, 1.45, Trim.TEXT)
		"quest", "ready":
			var color := QuestColors.GOLD if main else QuestColors.BLUE
			draw_circle(at, 4.0 + pulse, Color(color, 0.25))
			draw_circle(at, 4.5, color)
			draw_circle(at, 3.9, Trim.INK)
			draw_string(font, at + Vector2(-5, 3), "!" if kind == "quest" else "?", HORIZONTAL_ALIGNMENT_CENTER, 10, UiFont.px(8), color)
		"service":
			draw_circle(at, 2.5, QuestColors.GREEN)
		"gate":
			draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), Color(0.1, 0.07, 0.05))
			draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(1.0, 0.92, 0.7))
			if not follow and not label.is_empty():
				var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFont.px(8)).x
				var spot := Vector2(clampf(at.x - width * 0.5, 2, size.x - width - 2), clampf(at.y - 6, 9, size.y - 2))
				draw_string_outline(font, spot, label, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFont.px(8), 3, Color(0, 0, 0, 0.9))
				draw_string(font, spot, label, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFont.px(8), Color(1.0, 0.92, 0.7))
		"chest":
			draw_rect(Rect2(at - Vector2(2.5, 2), Vector2(5, 4)), Color(0.55, 0.33, 0.16))
			draw_line(at + Vector2(-2.5, -0.5), at + Vector2(2.5, -0.5), Color(1.0, 0.82, 0.3), 1.0)
		"waystone":
			draw_texture_rect(Trim.art("waystone_open"), Rect2(at - Vector2(5, 5), Vector2(10, 10)), false)
		"station":
			draw_rect(Rect2(at - Vector2(2, 1.5), Vector2(4, 3)), Color(0.8, 0.8, 0.85))
		"fish":
			draw_line(at + Vector2(-2, 0), at + Vector2(2, 0), Color(0.75, 0.95, 1.0), 1.0)
			draw_line(at + Vector2(-1, -1.5), at + Vector2(1, -1.5), Color(0.75, 0.95, 1.0), 1.0)
		"item":
			draw_circle(at, 1.5 + pulse, Color(1.0, 0.95, 0.5, 0.9))
		"enemy":
			_draw_diamond(at, 2.4, Trim.INK)
			_draw_diamond(at, 1.6, Color("ff6965"))
		"elite":
			draw_circle(at, 2.5, Color(1.0, 0.55, 0.15))
		"boss":
			draw_circle(at, 4.0 + pulse, Color(0.8, 0.2, 0.9, 0.35))
			draw_circle(at, 3.0, Color(0.6, 0.15, 0.7))
			draw_rect(Rect2(at - Vector2(1.5, 1), Vector2(1, 1)), Color.WHITE)
			draw_rect(Rect2(at + Vector2(0.5, -1), Vector2(1, 1)), Color.WHITE)
		"treasure":
			var red := Color(0.95, 0.2, 0.15)
			draw_line(at + Vector2(-3, -3), at + Vector2(3, 3), Color(0, 0, 0), 3.0)
			draw_line(at + Vector2(-3, 3), at + Vector2(3, -3), Color(0, 0, 0), 3.0)
			draw_line(at + Vector2(-3, -3), at + Vector2(3, 3), red, 1.5)
			draw_line(at + Vector2(-3, 3), at + Vector2(3, -3), red, 1.5)
		"rift":
			draw_circle(at, 4.5 + pulse, Color(0.7, 0.35, 1.0, 0.3))
			draw_circle(at, 3.0, Color(0.15, 0.05, 0.25))
			draw_arc(at, 2.4, _clock * 3.0, _clock * 3.0 + PI * 1.3, 8, Color(0.95, 0.75, 1.0), 1.0)
		"goal_main", "goal_side":
			var gold := QuestColors.GOLD if kind == "goal_main" else QuestColors.BLUE
			draw_circle(at, 5.5 + pulse * 1.5, Color(gold, 0.25))
			_draw_diamond(at, 4.2, Color(0.12, 0.08, 0.04))
			_draw_diamond(at, 3.0, gold)
			draw_rect(Rect2(at + Vector2(-0.5, -2), Vector2(1, 2.5)), Color(0.12, 0.08, 0.04))
			draw_rect(Rect2(at + Vector2(-0.5, 1), Vector2(1, 1)), Color(0.12, 0.08, 0.04))
		"goal_gate":
			draw_arc(at, 6.0 + pulse * 1.5, 0.0, TAU, 16, Color(1.0, 0.8, 0.2, 0.9), 1.2)
			draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), Color(0.1, 0.07, 0.05))
			draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(1.0, 0.8, 0.2))
			if not label.is_empty():
				var text := "→ " + label
				var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFont.px(8)).x
				var spot := Vector2(clampf(at.x - width * 0.5, _area().position.x + 1, _area().end.x - width - 1), clampf(at.y - 8, _area().position.y + 8, _area().end.y - 2))
				draw_string_outline(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFont.px(8), 3, Color(0, 0, 0, 0.9))
				draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFont.px(8), Color(1.0, 0.85, 0.35))
		"secret":
			draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(0.82, 0.55, 1.0))
		_:
			draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color(0.38, 0.83, 0.98))

## Sun by day, moon by night, grey underground.
func _draw_sky_clock(at: Vector2) -> void:
	if day_time < 0.0:
		draw_circle(at, 3.5, Color(0.45, 0.42, 0.5))
		return
	var night := day_time >= 0.8 or day_time < 0.22
	if night:
		draw_circle(at, 3.8, Color(0.92, 0.94, 1.0))
		draw_circle(at + Vector2(1.6, -1.0), 3.2, Color("191e35"))
	else:
		var warm := day_time < 0.32 or day_time >= 0.7
		var sun := Color("fb994f") if warm else Color("ffdc79")
		for i in 8:
			var ray := Vector2.from_angle(i * PI / 4.0)
			draw_line(at + ray * 3.4, at + ray * 5, sun, 0.8)
		draw_circle(at, 2.7, sun)

func _draw_diamond(at: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius, 0), at + Vector2(0, radius), at + Vector2(-radius, 0)]), color)

func _draw_edge_arrow(area: Rect2, at: Vector2, color: Color, size_mult: float, tips: PackedVector2Array) -> void:
	var center := area.get_center()
	var direction := (at - center).normalized()
	var inner := area.grow(-5)
	var t := INF
	if absf(direction.x) > 0.001:
		t = minf(t, ((inner.end.x if direction.x > 0 else inner.position.x) - center.x) / direction.x)
	if absf(direction.y) > 0.001:
		t = minf(t, ((inner.end.y if direction.y > 0 else inner.position.y) - center.y) / direction.y)
	var tip := center + direction * t
	for other in tips:
		if other.distance_squared_to(tip) < 70.0:
			return
	tips.append(tip)
	var side := Vector2(-direction.y, direction.x)
	var a := tip + direction * 3.0 * size_mult
	var b := tip - direction * 2.0 * size_mult + side * 2.5 * size_mult
	var c := tip - direction * 2.0 * size_mult - side * 2.5 * size_mult
	draw_colored_polygon(PackedVector2Array([a + direction, b + side - direction, c - side - direction]), Color(0.08, 0.05, 0.03, 0.9))
	draw_colored_polygon(PackedVector2Array([a, b, c]), color)

func _draw_hero(at: Vector2) -> void:
	draw_circle(at, 7.5, Color("16182bc7"), true, -1, true)
	draw_arc(at, 7.4, 0, TAU, 36, UiStyle.TITLE, 0.78, true)
	draw_arc(at, 6.4, 0, TAU, 36, Color("4bc3dc"), 0.6, true)
	var side := Vector2(-facing.y, facing.x)
	var points := PackedVector2Array([at + facing * 5.0, at - facing * 3.0 + side * 3.5, at - facing * 1.5, at - facing * 3.0 - side * 3.5])
	var outline := PackedVector2Array([at + facing * 6.5, at - facing * 4.2 + side * 4.8, at - facing * 2.0, at - facing * 4.2 - side * 4.8])
	draw_colored_polygon(outline, Color(0.08, 0.06, 0.1))
	draw_colored_polygon(points, Color(1.0, 0.97, 0.9))
	draw_colored_polygon(PackedVector2Array([points[0], points[1], points[2]]), Trim.TEAL)
