extends RefCounted

## Shared by the encounter sprites, boss banner and field guide.
const GROUPS := {
	"woods": ["slime", "wolf", "windtail", "shaman"],
	"sky": ["bat", "wisp", "sentinel", "loot_imp"],
	"marsh": ["toad", "crab", "golem", "skeleton"],
	"ashes": ["ember_hound", "magma_golem", "ash_cultist", "shade"],
	"primal": ["guardian", "echo", "tempest", "vail"],
	"kings": ["bog_king", "crab_king", "giant", "crypt_lord"],
	"titans": ["ash_lord", "forge_titan", "pattern_voice", "pattern_shade"],
	"myths": ["ore_golem", "slime_king", "dusk_wolf", "giant_toad"],
	"legends": ["stone_crab", "rock_breaker", "spark_hound", "devourer"],
	"depths": ["adit_guardian", "tower_champion", "pattern_anchor", "abyss_mirror"],
	"vault": ["abyss", "vault_warden", "cistern_keeper", "storm_warden"],
}
const SPECIAL_NAMES := {
	"adit_guardian": "Страж жеоды", "tower_champion": "Чемпион башни",
	"pattern_anchor": "Якорь Узора", "abyss_mirror": "Отражение Бездны",
	"slime_king": "Студень, король слизней", "dusk_wolf": "Мрак, сумеречный волк",
	"giant_toad": "Квакша, жаба-исполин", "stone_crab": "Гранитный краб",
	"rock_breaker": "Скалобой", "spark_hound": "Искра, пламенный пёс",
	"abyss": "Хранитель Бездны", "devourer": "Пожиратель Узора",
	"vault_warden": "Страж хранилища", "cistern_keeper": "Хозяин цистерны",
	"storm_warden": "Грозовой страж",
}

static func kind_of(enemy: Node) -> String:
	for key in ["aspect", "legend"]:
		if enemy.has_meta(key):
			return str(enemy.get_meta(key))
	for key in ["cistern_keeper", "storm_warden", "devourer", "adit_guardian"]:
		if enemy.has_meta(key):
			return key
	return SkywardGame.enemy_kind(enemy)

static func name_of(enemy: Node) -> String:
	var kind := kind_of(enemy)
	if SPECIAL_NAMES.has(kind):
		return SPECIAL_NAMES[kind]
	return str(GameCatalogs.shared().bestiary.get(kind, {}).get("name", kind))

static func portrait(kind: String) -> Texture2D:
	return pose(kind, 0)

static var _poses := {}

static func pose(kind: String, frame: int) -> Texture2D:
	if not _poses.has(kind):
		for group in GROUPS:
			var row: int = GROUPS[group].find(kind)
			if row >= 0:
				_load_row(group, row, kind)
				break
	if not _poses.has(kind) or frame < 0 or frame > 3:
		return null
	return _poses[kind][frame]

static func _load_row(group: String, row: int, kind: String) -> void:
	var path := "res://assets/bestiary/%s.png" % group
	if not ResourceLoader.exists(path):
		return
	var sheet := load(path) as Texture2D
	if sheet == null:
		return
	# Independent mip chains keep the neighbour's wings out of small icons.
	# Hold only the four trimmed poses once the last user releases the sheet.
	var pixels := sheet.get_image() if DisplayServer.get_name() != "headless" else null
	var frames: Array[Texture2D] = []
	for frame in 4:
		var b: Array = REGIONS[group][row * 4 + frame]
		var rect := Rect2i(b[0], b[1], b[2], b[3])
		if pixels == null:
			var tile := AtlasTexture.new()
			tile.atlas = sheet
			tile.filter_clip = true
			tile.region = rect
			frames.append(tile)
		else:
			var image := pixels.get_region(rect)
			image.generate_mipmaps()
			frames.append(ImageTexture.create_from_image(image))
	_poses[kind] = frames

# Pixel bounds of the opaque silhouettes, in row order. Extra space is
# intentional for antialiasing and the slash trails on the final poses.
const REGIONS := {
	"ashes": [
		[62, 76, 221, 205], [352, 78, 237, 200], [647, 112, 236, 169], [938, 80, 252, 194],
		[52, 360, 239, 205], [336, 354, 264, 209], [642, 392, 231, 174], [926, 359, 277, 199],
		[54, 644, 207, 214], [337, 651, 254, 206], [632, 670, 255, 186], [895, 659, 320, 196],
		[67, 941, 201, 241], [352, 941, 237, 227], [648, 972, 239, 195], [924, 955, 285, 210],
	],
	"depths": [
		[67, 85, 203, 188], [346, 85, 232, 185], [655, 111, 208, 162], [927, 85, 284, 185],
		[31, 360, 239, 210], [302, 360, 279, 207], [615, 385, 272, 183], [911, 354, 311, 215],
		[69, 654, 196, 200], [358, 651, 207, 203], [664, 670, 209, 178], [978, 638, 206, 215],
		[60, 933, 216, 210], [342, 933, 235, 205], [636, 954, 236, 182], [933, 933, 286, 200],
	],
	"kings": [
		[40, 70, 250, 222], [341, 70, 262, 219], [643, 101, 260, 191], [934, 72, 292, 219],
		[29, 355, 261, 219], [329, 344, 270, 231], [635, 380, 267, 195], [933, 355, 293, 218],
		[45, 638, 226, 252], [336, 637, 245, 251], [634, 661, 252, 226], [926, 632, 304, 258],
		[27, 960, 258, 235], [327, 953, 265, 240], [623, 989, 273, 206], [915, 964, 316, 230],
	],
	"legends": [
		[59, 87, 238, 212], [339, 78, 249, 216], [634, 110, 247, 185], [918, 82, 275, 206],
		[60, 368, 233, 214], [329, 360, 261, 219], [636, 400, 252, 182], [908, 364, 292, 215],
		[66, 654, 233, 212], [351, 653, 243, 216], [644, 674, 239, 192], [927, 638, 273, 207],
		[52, 940, 251, 228], [326, 925, 283, 244], [626, 962, 257, 206], [908, 921, 302, 241],
	],
	"marsh": [
		[85, 87, 206, 200], [375, 76, 212, 208], [664, 123, 218, 167], [932, 74, 268, 213],
		[74, 359, 224, 217], [349, 346, 239, 220], [656, 373, 230, 202], [931, 346, 275, 230],
		[52, 652, 239, 219], [332, 627, 277, 241], [646, 669, 256, 203], [962, 623, 253, 251],
		[62, 947, 217, 232], [347, 940, 236, 233], [648, 969, 218, 210], [902, 947, 295, 231],
	],
	"myths": [
		[55, 62, 239, 230], [350, 61, 255, 225], [649, 92, 240, 197], [921, 61, 294, 224],
		[66, 368, 234, 224], [357, 353, 243, 219], [647, 399, 254, 185], [941, 360, 275, 218],
		[68, 660, 238, 206], [345, 655, 256, 209], [644, 683, 258, 181], [931, 643, 271, 219],
		[66, 949, 228, 228], [359, 944, 241, 230], [656, 977, 244, 200], [931, 936, 285, 241],
	],
	"primal": [
		[69, 76, 211, 219], [361, 70, 220, 221], [652, 111, 234, 181], [929, 73, 278, 219],
		[69, 378, 212, 203], [350, 380, 239, 202], [649, 422, 243, 161], [931, 383, 285, 192],
		[63, 653, 223, 241], [358, 660, 227, 235], [651, 699, 226, 190], [934, 656, 275, 234],
		[53, 960, 223, 229], [327, 967, 255, 218], [608, 1002, 271, 187], [900, 969, 315, 220],
	],
	"sky": [
		[40, 108, 257, 175], [350, 95, 251, 181], [660, 145, 218, 147], [923, 95, 296, 181],
		[83, 367, 179, 213], [358, 362, 221, 206], [651, 403, 214, 168], [923, 381, 296, 179],
		[43, 640, 247, 217], [348, 632, 252, 207], [650, 668, 238, 184], [939, 628, 292, 197],
		[57, 952, 226, 198], [359, 942, 223, 208], [656, 968, 225, 181], [907, 949, 307, 200],
	],
	"titans": [
		[35, 66, 251, 227], [353, 68, 237, 218], [643, 94, 237, 198], [919, 70, 298, 211],
		[37, 362, 239, 211], [321, 358, 262, 213], [631, 382, 268, 188], [931, 362, 295, 198],
		[44, 630, 242, 233], [345, 631, 248, 230], [643, 660, 241, 203], [940, 634, 283, 229],
		[45, 921, 238, 252], [336, 921, 257, 246], [633, 948, 254, 220], [931, 923, 291, 242],
	],
	"vault": [
		[56, 62, 246, 228], [339, 62, 257, 224], [635, 105, 255, 181], [914, 74, 302, 212],
		[40, 372, 262, 202], [327, 372, 256, 199], [632, 397, 248, 177], [913, 368, 305, 203],
		[45, 647, 248, 223], [323, 644, 262, 223], [611, 686, 282, 171], [895, 640, 319, 189],
		[65, 951, 227, 223], [333, 951, 260, 222], [630, 974, 261, 200], [907, 940, 315, 233],
	],
	"woods": [
		[94, 103, 169, 180], [387, 84, 184, 191], [671, 138, 190, 145], [955, 66, 212, 188],
		[80, 399, 198, 179], [358, 399, 239, 175], [664, 410, 225, 167], [941, 379, 257, 192],
		[78, 694, 208, 179], [368, 668, 221, 204], [659, 689, 224, 185], [951, 641, 242, 205],
		[64, 955, 198, 222], [353, 951, 208, 219], [642, 978, 224, 204], [907, 957, 285, 220],
	],
}
