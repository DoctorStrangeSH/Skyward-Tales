extends Node2D
class_name WorldNpc

signal interacted(source: Node2D)

const DIRECTIONAL_SPRITE_SCRIPT := preload("res://scripts/directional_sprite.gd")
const SPEECH_FONT := preload("res://assets/fonts/Alegreya-Medium.ttf")
const OUTFIT := preload("res://scripts/npc_appearance.gd")

@export var display_name: String = "Путник"
@export var outfit_color: Color = Color(0.53, 0.36, 0.66)
## Selects assets/sprites/npcs/<npc_id>.png; unknown ids fall back to a drawn figure.
@export var npc_id: String = ""

var visual: DirectionalSprite
## "", "quest", "ready" or "service" — set by SkywardGame every few frames.
var marker: String = ""
var marker_height := 30.0
## Companions travel with the hero and are never cleared with the region.
var is_companion: bool = false
var _marker_time: float = 0.0
## Daily life (VillageLife): walking between spots, speech bubbles, sleep.
var walk_speed: float = 38.0
## Another character's sprite to wear ("look" in the region data).
var look_id: String = ""
var asleep: bool = false
var sleep_on_arrival: bool = false
var bubble_text: String = ""
var bubble_time: float = 0.0
var _speech: Node2D
var _path: Array = []
## A villager keeps their route while they turn to listen to the player.
var attending := false
var _needs_route := false
var _shadow: Sprite2D
var _life_clock: float = 0.0
var _idle_moving: bool = false
var _traveller: OUTFIT

func _ready() -> void:
	add_to_group("interactables")
	var sheet := "res://assets/sprites/npcs/%s.png" % npc_id
	var look := look_id if not look_id.is_empty() else npc_id
	if OUTFIT.RESIDENTS.has(npc_id) and not DIRECTIONAL_SPRITE_SCRIPT.has_chibi(look):
		# Veira has no legacy sprite. Give the painted outfit a directional base.
		look = "librarian"
	if not look.is_empty() and DIRECTIONAL_SPRITE_SCRIPT.has_chibi(look):
		visual = DIRECTIONAL_SPRITE_SCRIPT.new() as DirectionalSprite
		visual.configure_chibi(look, 9.0, 0.84 if look == "scout" else 1.0)
		if look == "scout":
			marker_height = 40.0
		visual.set_direction_vector(Vector2.DOWN)
		visual.set_moving(false)
		add_child(visual)
	elif not npc_id.is_empty() and ResourceLoader.exists(sheet):
		visual = DIRECTIONAL_SPRITE_SCRIPT.new() as DirectionalSprite
		visual.configure(sheet, 4, 8, 1.0, 2.5)
		visual.offset = Vector2(0.0, -14.0)
		visual.set_direction_vector(Vector2.DOWN)
		visual.set_moving(true)  # gentle idle breathing
		_idle_moving = true
		add_child(visual)
	# In town Mira and Toren already wear their work outfits via NpcWander.
	# Keep their faces when they join, and dress Raina at the port as well.
	if visual != null and (is_companion or npc_id == "captain_raina"):
		_traveller = OUTFIT.new()
		add_child(_traveller)
		_traveller.setup_traveller(self)
	elif visual != null and OUTFIT.RESIDENTS.has(npc_id):
		_traveller = OUTFIT.new()
		add_child(_traveller)
		_traveller.setup(self, OUTFIT.RESIDENTS[npc_id], false)
	_shadow = GroundShadows.attach(self, 17.0, -0.5)
	queue_redraw()

func interact() -> void:
	say("", 0.0)
	# Asleep behind a door: no conversation, only a sleepy answer to a knock.
	if asleep and get_parent() != null and get_parent().has_method("knock_on_door"):
		get_parent().knock_on_door(self)
		return
	interacted.emit(self)

## A short line in a bubble above the head.
func say(text: String, duration: float = 4.5) -> void:
	bubble_text = text
	bubble_time = duration
	if not text.is_empty() and _speech == null:
		# Scenery and passers-by must not cover the lines of a speaker.
		_speech = Node2D.new()
		_speech.z_index = 65
		var unlit := CanvasItemMaterial.new()
		unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_speech.material = unlit
		_speech.draw.connect(_draw_bubble)
		add_child(_speech)
	if _speech != null:
		_speech.visible = not text.is_empty()
		_speech.queue_redraw()

## Walks through the points; on arrival may fall asleep (go indoors).
func walk_path(points: Array, sleep_after: bool = false) -> void:
	_path = points.duplicate()
	_needs_route = false
	sleep_on_arrival = sleep_after
	_wake()
	if visual != null and not attending:
		visual.set_moving(true)

## Keep the authored street corners, but go around houses, trees and water
## between them. Escort encounters supply their own path to walk_path().
func follow_streets(points: Array, sleep_after: bool = false) -> void:
	walk_path(points, sleep_after)
	_needs_route = true

func _plan_route() -> bool:
	var map := get_world_2d().navigation_map
	# A region can be rebuilt in the same frame as the walk order. Until the
	# new mesh is registered, the map can still belong to the previous island.
	var region: NavigationRegion2D = get_parent().world.navigation
	if NavigationServer2D.map_get_iteration_id(map) == 0 or NavigationServer2D.map_get_closest_point_owner(map, global_position) != region.get_rid():
		return false
	var from := global_position
	var route: Array = []
	for destination in _path:
		var leg := NavigationServer2D.map_get_path(map, from, destination, true)
		if leg.is_empty():
			stop_walking()
			return false
		for point in leg:
			if not point.is_equal_approx(from):
				route.append(point)
				from = point
	_path = route if not route.is_empty() else [global_position]
	_needs_route = false
	return true

func attend(value: bool, toward: Vector2) -> void:
	if visual != null:
		if value:
			visual.set_direction_vector(toward - global_position)
		if value != attending:
			visual.set_moving(_idle_moving or (not value and is_walking()))
	attending = value

func stop_walking() -> void:
	_path.clear()
	_needs_route = false
	sleep_on_arrival = false
	if visual != null:
		visual.set_direction_vector(Vector2.DOWN)
		visual.set_moving(_idle_moving)

func is_walking() -> bool:
	return not _path.is_empty()

func set_asleep(value: bool) -> void:
	asleep = value
	if value:
		stop_walking()
		attending = false
		say("", 0.0)
	if _shadow != null:
		_shadow.visible = not value
	if visual != null:
		visual.visible = not value
	queue_redraw()

func _wake() -> void:
	if asleep:
		set_asleep(false)

func set_marker(kind: String) -> void:
	if kind != marker:
		marker = kind
		queue_redraw()

func _process(delta: float) -> void:
	_life_clock += delta
	if _traveller != null:
		_traveller.tick(delta, true)
	if not marker.is_empty():
		_marker_time += delta
		queue_redraw()
	if bubble_time > 0.0:
		bubble_time -= delta
		if bubble_time <= 0.0:
			say("", 0.0)
		elif _speech != null:
			_speech.queue_redraw()
	if asleep:
		queue_redraw()
		return
	if attending or _path.is_empty() or (_needs_route and not _plan_route()):
		return
	# Consume the distance left in the frame, even on paths with many corners.
	var step := walk_speed * delta
	while step > 0.0 and not _path.is_empty():
		var target: Vector2 = _path[0]
		var to := target - global_position
		if to.length() <= step:
			global_position = target
			step -= to.length()
			_path.pop_front()
			if _path.is_empty():
				if visual != null:
					visual.set_moving(_idle_moving)
				if sleep_on_arrival:
					set_asleep(true)
		else:
			global_position += to.normalized() * step
			if visual != null:
				visual.set_direction_vector(to)
			break

func _draw() -> void:
	if asleep:
		# Indoors: only a sleepy "z z" above the door.
		var font := UiFont.font()
		for i in 2:
			var rise := fmod(_life_clock * 0.6 + i * 0.5, 1.0)
			draw_string(font, Vector2(4 + i * 4 + rise * 4, -14 - rise * 12), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, UiFont.px(8 + i * 2), Color(0.85, 0.9, 1.0, 1.0 - rise))
	if not marker.is_empty():
		# Gentle bob so the marker catches the eye.
		var bob := roundf(sin(_marker_time * 4.0) * 1.5)
		WorldArt.draw_prop(self, "props/marker_%s.png" % marker, false, Vector2(0, -marker_height + bob))
		draw_set_transform(Vector2.ZERO)
	if visual != null or asleep:
		return
	draw_rect(Rect2(-7, 5, 14, 4), Color(0.10, 0.12, 0.15, 0.4))
	draw_rect(Rect2(-5, -2, 10, 10), outfit_color)
	draw_rect(Rect2(-4, -9, 8, 8), Color(0.84, 0.65, 0.48))
	draw_rect(Rect2(-5, -11, 10, 4), Color(0.77, 0.78, 0.80))

## Return a box relative to the speaker, in HUD coordinates. Test the
## whole line against the map, including when only its last word overlaps.
static func speech_box(at: Vector2, view: Vector2, size: Vector2, above: float, zoom: float) -> Rect2:
	var left := clampf(at.x - size.x * 0.5, 5.0, view.x - size.x - 5.0)
	var top := at.y - above * zoom - size.y
	var map_left := view.x - WorldMinimap.HUD_SIZE.x - 8.0
	var map_bottom := WorldMinimap.HUD_SIZE.y + 12.0
	var touches_map := left + size.x > map_left and top < map_bottom
	if top < 60.0 or touches_map:
		# Prefer the side facing away from the map, then fit below it.
		var gap := 14.0 * zoom + 6.0
		left = at.x - gap - size.x if at.x > view.x * 0.5 else at.x + gap
		var minimum := map_bottom if left + size.x > map_left else 66.0
		top = maxf(at.y - 18.0 * zoom - size.y * 0.5, minimum)
	return Rect2(Vector2(left, top) - at, size)

func _draw_bubble() -> void:
	if bubble_text.is_empty():
		return
	# Keep lettering legible on both camera settings. Move the bubble to
	# the side when it would overlap notifications along the top edge.
	var canvas := get_global_transform_with_canvas()
	var zoom := canvas.get_scale().x
	var view := get_viewport_rect().size
	if not Rect2(Vector2.ZERO, view).has_point(canvas.origin):
		return
	var width := minf(155.0, ceilf(SPEECH_FONT.get_string_size(bubble_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x) + 12.0)
	var height := SPEECH_FONT.get_multiline_string_size(bubble_text, HORIZONTAL_ALIGNMENT_LEFT, width - 12.0, 11).y + 6.0
	var above := maxf(marker_height + (18.0 if not marker.is_empty() else 3.0), 54.0 if attending else 44.0)
	var box := speech_box(canvas.origin, view, Vector2(width, height), above, zoom)
	var pointer: PackedVector2Array
	if box.end.x <= 0 or box.position.x >= 0:
		var side := 1.0 if box.position.x >= 0 else -1.0
		var edge := box.position.x if side > 0 else box.end.x
		var y := clampf(-18.0 * zoom, box.position.y + 5.0, box.end.y - 5.0)
		pointer = PackedVector2Array([Vector2(edge, y - 4), Vector2(edge, y + 4), Vector2(edge - side * 5, y)])
	else:
		var x := clampf(0.0, box.position.x + 5, box.end.x - 5)
		pointer = PackedVector2Array([Vector2(x - 4, box.end.y), Vector2(x + 4, box.end.y), Vector2(x, box.end.y + 5)])
	var fade := clampf(bubble_time / 0.4, 0.0, 1.0)
	var gold := Color(UiStyle.GOLD, fade)
	_speech.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE / zoom)
	_speech.draw_rect(box.grow(2), Color("140c14", 0.5 * fade))
	_speech.draw_rect(box.grow(1), gold)
	_speech.draw_rect(box, Color(UiStyle.SLOT_BG, 0.95 * fade))
	_speech.draw_colored_polygon(pointer, gold)
	_speech.draw_multiline_string(SPEECH_FONT, box.position + Vector2(6, 3 + SPEECH_FONT.get_ascent(11)), bubble_text, HORIZONTAL_ALIGNMENT_CENTER, width - 12.0, 11, -1, Color(UiStyle.TEXT, fade))
	_speech.draw_set_transform(Vector2.ZERO)
