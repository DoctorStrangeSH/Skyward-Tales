extends Control
class_name WorldOverview

## The whole world (map tab "Мир"): every land as a little floating island
## at its "map_pos" from regions.json, rope
## bridges between gates, caves and dungeons as dark entrances. Shows the
## hero, awakened sky stones (◆ — click the land to travel there), quest
## badges (! main / ! side / ? reward) and the road to the main goal.

signal travel_requested(region_id: String)

const MARGIN_X := 46.0
const MARGIN_TOP := 32.0
const MARGIN_BOTTOM := 40.0
const SKY := preload("res://assets/ui/starfall.png")
const MIST := preload("res://assets/world_hd/sky/cloud_bank.png")
const MILL := preload("res://assets/world_hd/sky/windmill_island.png")
const CASTLE := preload("res://assets/world_hd/sky/castle_island.png")
const BRIDGE := preload("res://assets/world_hd/sky/linked_islets.png")
const CLIFF := preload("res://assets/ui/title_islet_0_hd.png")
const GROVE := preload("res://assets/ui/title_islet_1_hd.png")
const TOWER := preload("res://assets/ui/hud/ruined_tower.png")
const POINTER := preload("res://assets/ui/hud/player.png")
const Trim := preload("res://scripts/hud_trim.gd")

var current: String = ""
var visited: Dictionary = {}
var awake: Array = []
var badges: Dictionary = {}
var goal_route: Array = []
var hovered: String = ""
var _clock := 0.0
var _clouds: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_exited.connect(func() -> void:
		hovered = ""
		mouse_default_cursor_shape = CURSOR_ARROW)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 14:
		_clouds.append([rng.randf(), rng.randf(), rng.randf_range(10, 22), rng.randf_range(0.6, 1.4)])

func set_world(current_region: String, visited_regions: Dictionary, awake_regions: Array = [], quest_badges: Dictionary = {}, route: Array = []) -> void:
	current = current_region
	visited = visited_regions.duplicate()
	awake = awake_regions.duplicate()
	badges = quest_badges.duplicate(true)
	goal_route = route.duplicate()
	queue_redraw()

func _process(delta: float) -> void:
	if is_visible_in_tree():
		_clock += delta
		queue_redraw()

func _point(region_id: String) -> Vector2:
	var p: Variant = RegionCatalog.get_region(region_id).get("map_pos", [0.5, 0.5])
	var usable := size - Vector2(MARGIN_X * 2.0, MARGIN_TOP + MARGIN_BOTTOM)
	return Vector2(MARGIN_X, MARGIN_TOP) + Vector2(float(p[0]), float(p[1])) * usable

func _underground(region_id: String) -> bool:
	return RegionCatalog.is_underground(RegionCatalog.style(region_id))

func _seen(region_id: String) -> bool:
	return visited.has(region_id) or region_id == current

## The land's footprint on the map.
func _rect(region_id: String) -> Rect2:
	var at := _point(region_id)
	var footprint := Vector2(56, 35)
	if _underground(region_id):
		footprint = Vector2(32, 24)
	elif region_id == "greenreach":
		footprint = Vector2(64, 46)
	return Rect2((at - footprint * 0.5).round(), footprint)

func region_at(point: Vector2) -> String:
	for region_id in RegionCatalog.ids():
		if _rect(region_id).grow(4).has_point(point):
			return str(region_id)
	return ""

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var now := region_at(event.position)
		if now != hovered:
			hovered = now
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if awake.has(now) and now != current else CURSOR_ARROW
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var region_id := region_at(event.position)
		if not region_id.is_empty() and awake.has(region_id) and region_id != current:
			travel_requested.emit(region_id)
			accept_event()

## What the bottom line says about the hovered land.
func info_text() -> String:
	if hovered.is_empty():
		return "◆  Нажмите на остров с пробуждённым камнем для перехода.     !  Задание     ?  Награда"
	if not _seen(hovered):
		return "Неизведанная земля. Рекомендуемый уровень: %d." % RegionCatalog.level(hovered)
	var text := "%s · ур. %d" % [RegionCatalog.display_name(hovered), RegionCatalog.level(hovered)]
	if hovered == current:
		text += " — вы здесь"
	elif awake.has(hovered):
		text += " — ЛКМ: переместиться"
	elif RegionCatalog.waystone(hovered) is Array:
		text += " — небесный камень спит"
	var marks: Dictionary = badges.get(hovered, {})
	if marks.has("main"):
		text += " · сюжет"
	if marks.has("side"):
		text += " · задание"
	if marks.has("turnin"):
		text += " · награда ждёт"
	if marks.has("offer"):
		text += " · новое задание"
	return text

# --- Drawing ------------------------------------------------------------------

func _draw() -> void:
	_draw_sky()
	# Use the same lands as hit testing. Hidden rooms have no map position.
	var regions := RegionCatalog.ids()
	var drawn := {}
	for region_id in regions:
		for gate in RegionCatalog.get_region(region_id).get("gates", []):
			var target := str(gate.get("target", ""))
			var key := [str(region_id), target]
			key.sort()
			if not regions.has(target) or drawn.has(str(key)):
				continue
			drawn[str(key)] = true
			_draw_link(str(region_id), target)
	_draw_route()
	for region_id in regions:
		_draw_island(str(region_id))
	for region_id in regions:
		_draw_marks(str(region_id))
	_draw_info()
	draw_rect(Rect2(Vector2.ZERO, size).grow(-0.5), Color("a18156"), false, 1.0)

func _draw_sky() -> void:
	var sky_size := SKY.get_size()
	sky_size.y = sky_size.x * size.y / maxf(size.x, 1)
	draw_texture_rect_region(SKY, Rect2(Vector2.ZERO, size), Rect2(Vector2.ZERO, sky_size), Color("68789b"))
	for cloud in _clouds:
		var x := fmod(float(cloud[0]) * size.x + _clock * 3.0 * float(cloud[3]), size.x + 120.0) - 60.0
		var point := Vector2(x, float(cloud[1]) * size.y)
		var extent := Vector2(5, 2.7) * float(cloud[2])
		draw_texture_rect(MIST, Rect2(point - extent * 0.5, extent), false, Color("bccaff36"))
	draw_texture_rect(Trim.art("compass"), Rect2(13, 10, 30, 30), false)

func _edge_point(region_id: String, toward: Vector2) -> Vector2:
	var rect := _rect(region_id)
	var center := rect.get_center()
	var direction := (toward - center)
	if direction.length() < 0.01:
		return center
	var half := rect.size * 0.29
	var t := minf(half.x / maxf(0.001, absf(direction.x)), half.y / maxf(0.001, absf(direction.y)))
	return center + direction * minf(t, 1.0)

func _draw_link(a: String, b: String) -> void:
	var known := _seen(a) and _seen(b)
	var half_known := _seen(a) or _seen(b)
	var start := _edge_point(a, _point(b))
	var end := _edge_point(b, _point(a))
	if _underground(a) or _underground(b):
		# Stairs into the dark: a dotted line.
		var steps := int(start.distance_to(end) / 4.0)
		for i in steps:
			if i % 2 == 0:
				draw_line(start.lerp(end, float(i) / steps), start.lerp(end, float(i + 1) / steps), Color(0.98, 0.75, 0.49, 0.9 if half_known else 0.5), 1.5)
		return
	# A rope bridge with a gentle sag.
	var alpha := 1.0 if known else (0.86 if half_known else 0.55)
	var points := PackedVector2Array()
	var count := 14
	for i in count + 1:
		var t := float(i) / count
		points.append(start.lerp(end, t) + Vector2(0, sin(t * PI) * 5.0))
	draw_polyline(points, Color(0.2, 0.13, 0.08, alpha), 3.0)
	draw_polyline(points, Color(1.0, 0.81, 0.57, alpha), 1.0)
	for i in range(1, count):
		var p := points[i]
		draw_line(p + Vector2(0, -1.5), p + Vector2(0, 1.5), Color(0.45, 0.3, 0.18, alpha), 1.0)

## The road to the main goal: glowing dashes along the bridges.
func _draw_route() -> void:
	if goal_route.size() < 2:
		return
	for i in goal_route.size() - 1:
		var a := str(goal_route[i])
		var b := str(goal_route[i + 1])
		if RegionCatalog.is_hidden(a) or RegionCatalog.is_hidden(b):
			continue
		var start := _point(a)
		var end := _point(b)
		var length := start.distance_to(end)
		var dash := 6.0
		var offset := fmod(_clock * 14.0, dash * 2.0)
		var d := -offset
		while d < length:
			var from := start.lerp(end, clampf(d / length, 0, 1)) + Vector2(0, sin(clampf(d / length, 0, 1) * PI) * 5.0)
			var to := start.lerp(end, clampf((d + dash) / length, 0, 1)) + Vector2(0, sin(clampf((d + dash) / length, 0, 1) * PI) * 5.0)
			draw_line(from, to, Color(1.0, 0.82, 0.3, 0.95), 2.0)
			d += dash * 2.0

func _island_art(region_id: String) -> Texture2D:
	if _underground(region_id):
		return TOWER
	match region_id:
		"greenreach", "haven":
			return MILL
		"sky_heart", "sky_island":
			return CASTLE
		"wind_spires", "sky_rift":
			return BRIDGE
		"moonlit_grove", "misty_marsh":
			return GROVE
	return CLIFF

func _draw_island(region_id: String) -> void:
	var rect := _rect(region_id)
	var seen := _seen(region_id)
	var center := rect.get_center()
	var active := hovered == region_id or current == region_id
	var art := _island_art(region_id)
	var extent := art.get_size() * minf(rect.size.x / art.get_width(), (rect.size.y + 10) / art.get_height())
	var bob := roundf(sin(_clock * 1.2 + rect.position.x * 0.05))
	var dest := Rect2((center - extent * 0.5 + Vector2(0, bob)).round(), extent.round())
	if active:
		draw_set_transform(center + Vector2(0, 6), 0.0, Vector2(1.0, 0.47))
		draw_arc(Vector2.ZERO, rect.size.x * 0.55, 0, TAU, 48, UiStyle.GOLD, 1.6, true)
		draw_arc(Vector2.ZERO, rect.size.x * 0.6, 0, TAU, 48, Color(UiStyle.GOLD, 0.45), 0.8, true)
		draw_set_transform(Vector2.ZERO)
	var tint: Color = Color.WHITE.lerp(RegionCatalog.map_color(region_id), 0.28) if seen else Color("556395")
	draw_texture_rect(art, dest, false, tint.lightened(0.2) if active else tint)
	if not seen:
		draw_texture_rect(MIST, Rect2(center - Vector2(26, 10), Vector2(52, 23)), false, Color("c2d2ffb0"))
		var pos := center + Vector2(-7, 4)
		draw_string_outline(UiStyle.DISPLAY_FONT, pos, "?", HORIZONTAL_ALIGNMENT_CENTER, 14, 14, 4, Trim.INK)
		draw_string(UiStyle.DISPLAY_FONT, pos, "?", HORIZONTAL_ALIGNMENT_CENTER, 14, 14, UiStyle.TEXT)
	_draw_label(region_id, Vector2(center.x, rect.position.y - 6), seen, active)

func _draw_label(region_id: String, at: Vector2, seen: bool, active: bool) -> void:
	var font := UiFont.font()
	var level := RegionCatalog.level(region_id)
	var label := ("  " if seen else "ур. ") + str(level)
	var name_text := RegionCatalog.display_name(region_id) if seen else ""
	var font_size := UiFont.px(8)
	var width := font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var total := width + font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var start := Vector2(clampf(at.x - total * 0.5, 6, size.x - total - 6), at.y).round()
	var plaque := Rect2(start + Vector2(-4, -9), Vector2(total + 8, 13))
	draw_rect(plaque, Color("0d1329eb"))
	draw_rect(plaque, UiStyle.GOLD if active else Color("636481"), false, 0.75)
	var danger := current != "" and level >= RegionCatalog.level(current) + 4
	draw_string(font, start, name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, UiStyle.TITLE)
	draw_string(font, start + Vector2(width, 0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("ffac8b") if danger else UiStyle.TEAL)

## Sky stone, quest badges and the hero on top of every land.
func _draw_marks(region_id: String) -> void:
	var rect := _rect(region_id)
	var font := UiFont.font()
	var pulse := 0.5 + 0.5 * sin(_clock * 4.0)
	if RegionCatalog.waystone(region_id) is Array and _seen(region_id):
		var at := Vector2(rect.end.x - 2, rect.position.y + 2)
		if awake.has(region_id):
			draw_circle(at, 6.0 + pulse, Color(0.4, 0.95, 1.0, 0.3))
			_diamond(at, 4.5, Color(0.06, 0.12, 0.16))
			_diamond(at, 3.4, Color(0.5, 0.97, 1.0))
		else:
			_diamond(at, 4.0, Color(0.06, 0.12, 0.16, 0.8))
			_diamond(at, 2.6, Color(0.4, 0.45, 0.5))
	var marks: Dictionary = badges.get(region_id, {})
	var x := rect.position.x + 2.0
	for kind in ["main", "side", "turnin", "offer"]:
		if not marks.has(kind):
			continue
		var at := Vector2(x, rect.position.y + 2)
		var color: Color = QuestColors.GOLD if kind == "main" or marks.has(kind + "_main") else QuestColors.BLUE
		var radius := 5.0 if kind == "main" else 4.0
		if kind == "main":
			draw_circle(at, radius + 2.0 + pulse * 1.5, Color(color, 0.3))
		draw_circle(at, radius + 1.0, Color(0.1, 0.06, 0.04))
		draw_circle(at, radius, color)
		draw_string(font, at + Vector2(-2, 3), "?" if kind == "turnin" else "!", HORIZONTAL_ALIGNMENT_LEFT, -1, UiFont.px(8), Color(0.1, 0.06, 0.04))
		x += radius * 2.0 + 2.0
	if region_id == current:
		var hero := rect.get_center()
		draw_circle(hero, 9.0 + pulse, Trim.INK)
		draw_arc(hero, 9.0 + pulse, 0.0, TAU, 24, UiStyle.TEAL, 1.0, true)
		draw_texture_rect(POINTER, Rect2(hero - Vector2(8, 8), Vector2(16, 16)), false)

func _diamond(at: Vector2, radius: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -radius), at + Vector2(radius, 0), at + Vector2(0, radius), at + Vector2(-radius, 0)]), color)

func _draw_info() -> void:
	var font := UiFont.font()
	var bar := Rect2(0, size.y - 14, size.x, 14)
	draw_rect(bar, Trim.INK)
	draw_string(font, bar.position + Vector2(6, 10), info_text(), HORIZONTAL_ALIGNMENT_LEFT, size.x - 12, UiFont.px(8), Color(1.0, 0.9, 0.65) if not hovered.is_empty() else Color(0.8, 0.85, 0.9))
