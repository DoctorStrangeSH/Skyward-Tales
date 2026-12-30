extends RefCounted

## Shared mipmapped regions for the illustrated portraits and ability icons.
## Reuse the same region on the bar, in the book and while dragging.
const PORTRAITS := preload("res://assets/ui/callings.png")
const ABILITIES := preload("res://assets/ui/abilities.png")
const EQUIPMENT := preload("res://assets/ui/equipment.png")
const ITEMS := {
	"traveler_sword": 0, "hunting_bow": 1, "wooden_shield": 2, "iron_shield": 3, "copper_axe": 4,
	"leather_armor": 5, "steel_mail": 6, "travel_cloak": 7, "hunter_cloak": 8, "keeper_robe": 9,
	"copper_ring": 10, "storm_ring": 11, "silver_earrings": 12, "mana_amulet": 13, "ancient_relic": 14,
	"iron_ore": 15, "copper_ore": 16, "wood": 17, "healroot": 18, "slime_gel": 19,
	"amethyst": 20, "bread": 21, "bluebell": 23, "tome_of_forgetting": 24,
}
const ICONS := {
	"skill_lunge": 0, "skill_slash": 0, "skill_guardian_oath": 1, "guard_shield": 1,
	"skill_blade_wave": 2, "skill_lifeblood": 3, "skill_shockwave": 4,
	"skill_volley": 5, "skill_snare": 6, "skill_dodge": 7, "skill_fleet": 7,
	"skill_keen_eye": 8, "skill_steady_hand": 8, "wind_rune": 9,
	"skill_fireball": 10, "skill_frostbolt": 11, "skill_chain_lightning": 12,
	"apprentice_staff": 13, "mana_potion": 14,
	"skill_fire_wave": 15, "skill_ice_wall": 16, "skill_crystal_totem": 16,
	"skill_ball_lightning": 17, "skill_imbue": 19, "skill_book": 18,
	"skill_spirit_wolf": 20, "skill_war_cry": 20, "health_potion": 21,
	"skill_toughness": 22, "skill_treasure_sense": 23, "sky_seal": 24,
}
static var _sheets := {}
static var _icons := {}

static func portrait(index: int) -> Texture2D:
	return _region(PORTRAITS, Vector2i(3, 2), index)

static func icon(path: String) -> Texture2D:
	if path.is_empty():
		return null
	var id := path.get_file().get_basename()
	if path.begins_with("icons/"):
		if ICONS.has(id):
			return _region(ABILITIES, Vector2i(5, 5), ICONS[id])
		if ITEMS.has(id):
			return _region(EQUIPMENT, Vector2i(5, 5), ITEMS[id])
	return WorldArt.texture(path) if ResourceLoader.exists("res://assets/" + path) else null

static func _region(source: Texture2D, grid: Vector2i, index: int) -> Texture2D:
	if not _sheets.has(source):
		_sheets[source] = source
		var pixels := source.get_image()
		if pixels != null and not pixels.is_empty():
			if pixels.is_compressed():
				pixels.decompress()
			if pixels.generate_mipmaps() == OK:
				_sheets[source] = ImageTexture.create_from_image(pixels)
		_icons[source] = {}
	if not _icons[source].has(index):
		var tile := AtlasTexture.new()
		tile.atlas = _sheets[source]
		var cell := source.get_size() / Vector2(grid)
		@warning_ignore("integer_division")
		var pos := Vector2(index % grid.x, index / grid.x)
		tile.region = Rect2(pos * cell, cell).grow(-3.0)
		tile.filter_clip = true
		_icons[source][index] = tile
	return _icons[source][index]
