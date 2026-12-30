extends RefCounted

## Widths are in world units. The painter's sources are much larger than
## two texels per unit. Keep one filtered version for all uses of each prop.
const ROOT := "res://assets/world_hd/meadow/"
const ORCHARD := [
	Rect2i(117, 97, 399, 416), Rect2i(627, 15, 606, 532),
	Rect2i(43, 666, 545, 508), Rect2i(650, 649, 572, 528),
]
const PROPS := {
	"day_tree_0.png": ["oak0", 65], "day_tree_1.png": ["oak1", 72],
	"day_tree_2.png": ["oak2", 58], "day_tree_3.png": ["oak0", 71],
	"haven_tree_0.png": ["oak3", 69],
	"decor_wagon.png": ["merchant_cart", 75],
	"village_sign.png": ["trail_signpost", 32],
	"village_fence_h.png": ["wood_fence", 36],
	"village_house_wine.png": ["cottage", 99],
	"greenreach/flower_box.png": ["flower_planter", 35],
	"banner_lantern.png": ["banner_lantern", 36],
}
static var _cache := {}

static func art(key: String) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	var tree := key.begins_with("oak")
	var path := ROOT + ("orchard" if tree else key) + ".png"
	var source := load(path) as Texture2D
	var crop := ORCHARD[int(key[-1])] as Rect2i if tree else Rect2i(Vector2i.ZERO, source.get_size())
	var pixels := source.get_image() if DisplayServer.get_name() != "headless" else null
	if pixels == null:
		var tile := AtlasTexture.new()
		tile.atlas = source
		tile.region = crop
		_cache[key] = tile
	else:
		var image := pixels.get_region(crop)
		image.generate_mipmaps()
		_cache[key] = ImageTexture.create_from_image(image)
	return _cache[key]

static func fit(sprite: Sprite2D, file: String, factor: float) -> void:
	var size := sprite.texture.get_size()
	sprite.scale = Vector2.ONE * float(PROPS[file][1]) * factor / size.x
	sprite.offset = -Vector2(size.x * 0.5, size.y * (0.945 if file.contains("_tree_") else 0.96))
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
