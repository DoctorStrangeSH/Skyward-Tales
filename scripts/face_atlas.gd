extends RefCounted

## Shared by the hero picker, save slots and dialogue. Keep the original
## portraits for minor characters and for the map and its small markers.
const SHEET := preload("res://assets/ui/faces.png")
const CAST := [
	"hero_m", "hero_f", "elder", "cartographer",
	"merchant", "hunter", "blacksmith", "grove_warden",
	"miner", "archivist", "vail", "herbalist",
	"alchemist", "settler_woodcutter", "settler_cook", "settler_fisher",
]

static func get_face(id: String) -> Texture2D:
	var i := CAST.find(id)
	if i < 0:
		return WorldArt.texture("sprites/portraits/%s.png" % id)
	var atlas := AtlasTexture.new()
	atlas.atlas = SHEET
	var cell := SHEET.get_size() / 4.0
	# A narrow inset keeps adjacent portraits out of the bilinear filter.
	var origin := Vector2(i % 4, floori(i / 4.0)) * cell
	atlas.region = Rect2(origin, cell).grow(-2.0)
	atlas.filter_clip = true
	return atlas
