extends Node2D
class_name Waystone

## Sky stone: touch it once to awaken, then travel between awakened stones
## from the world map (M).

signal used(stone: Waystone)

var region_id: String = ""
var awake: bool = false

func _ready() -> void:
	add_to_group("interactables")
	queue_redraw()

func interact() -> void:
	used.emit(self)

func set_awake(value: bool) -> void:
	awake = value
	queue_redraw()

func _draw() -> void:
	if region_id == "greenreach":
		var tint := Color.WHITE if awake else Color(0.82, 0.83, 0.87)
		var tex := WorldArt.texture("world_hd/greenreach/wayshrine.png")
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		draw_texture_rect(tex, Rect2(-20, -49, 40, 49), false, tint)
		return
	WorldArt.draw_prop(self, "props/waystone_on.png" if awake else "props/waystone_off.png")
