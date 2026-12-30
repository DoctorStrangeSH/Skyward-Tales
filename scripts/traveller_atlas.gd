extends RefCounted

## Native facings from the owner's Skyward_Tales_All_Sprites pack
## (sprites/hd/redrawn/hero). Keep their true proportions and build a
## single strip at the resolution of the standing hero, shared by previews.
const ART := [
	preload("res://assets/world_hd/travellers/hero/down.png"),
	preload("res://assets/world_hd/travellers/hero/down_right.png"),
	preload("res://assets/world_hd/travellers/hero/right.png"),
	preload("res://assets/world_hd/travellers/hero/up_right.png"),
	preload("res://assets/world_hd/travellers/hero/up.png"),
	preload("res://assets/world_hd/travellers/hero/up_left.png"),
	preload("res://assets/world_hd/travellers/hero/left.png"),
	preload("res://assets/world_hd/travellers/hero/down_left.png"),
]
const CELL := Vector2i(48, 80)
const HEIGHT := 72
const SOLE := 76
static var _strip: Texture2D

static func texture() -> Texture2D:
	if _strip == null:
		var strip := Image.create_empty(CELL.x * ART.size(), CELL.y, false, Image.FORMAT_RGBA8)
		for index in ART.size():
			var frame: Image = ART[index].get_image()
			if frame.is_compressed():
				frame.decompress()
			frame.convert(Image.FORMAT_RGBA8)
			var width := roundi(float(HEIGHT) * frame.get_width() / frame.get_height())
			frame.resize(width, HEIGHT, Image.INTERPOLATE_LANCZOS)
			var origin := Vector2i(CELL.x * index + roundi((CELL.x - width) * 0.5), SOLE - HEIGHT)
			strip.blit_rect(frame, Rect2i(Vector2i.ZERO, frame.get_size()), origin)
		strip.fix_alpha_edges()
		_strip = ImageTexture.create_from_image(strip)
	return _strip
