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
		[42, 20, 253, 274], [345, 16, 274, 277], [631, 19, 298, 265], [943, 8, 306, 257],
		[14, 321, 288, 286], [323, 317, 293, 292], [636, 319, 289, 281], [938, 322, 313, 281],
		[28, 625, 262, 296], [316, 635, 303, 282], [632, 625, 271, 292], [903, 656, 347, 261],
		[43, 943, 248, 301], [323, 946, 296, 292], [649, 950, 250, 295], [899, 945, 343, 299],
	],
	"depths": [
		[17, 0, 266, 268], [322, 5, 281, 266], [638, 29, 308, 235], [946, 11, 304, 261],
		[1, 305, 294, 275], [303, 315, 317, 266], [637, 276, 264, 305], [901, 338, 353, 238],
		[27, 605, 233, 272], [317, 614, 264, 258], [630, 612, 252, 259], [899, 625, 343, 244],
		[8, 894, 267, 337], [298, 912, 299, 287], [607, 911, 257, 310], [864, 916, 388, 293],
	],
	"kings": [
		[8, 16, 296, 272], [313, 28, 301, 254], [627, 9, 301, 276], [942, 20, 310, 265],
		[6, 317, 299, 270], [318, 320, 299, 259], [633, 317, 289, 271], [934, 317, 319, 270],
		[5, 617, 308, 283], [334, 617, 289, 287], [632, 634, 293, 261], [925, 622, 329, 277],
		[9, 912, 289, 320], [307, 921, 307, 310], [614, 918, 282, 309], [897, 918, 357, 305],
	],
	"legends": [
		[16, 14, 290, 281], [324, 20, 291, 262], [635, 20, 284, 266], [934, 22, 303, 275],
		[11, 322, 296, 281], [318, 326, 298, 281], [627, 339, 284, 261], [911, 322, 334, 286],
		[35, 635, 277, 277], [336, 637, 283, 267], [638, 640, 274, 259], [912, 636, 331, 252],
		[13, 948, 289, 268], [329, 942, 294, 267], [631, 937, 282, 283], [936, 937, 310, 291],
	],
	"marsh": [
		[24, 37, 264, 244], [333, 13, 274, 279], [651, 41, 270, 239], [945, 20, 297, 265],
		[12, 322, 283, 275], [323, 322, 287, 275], [642, 337, 274, 257], [934, 328, 313, 283],
		[12, 631, 289, 281], [324, 631, 291, 285], [651, 638, 265, 287], [940, 627, 310, 289],
		[18, 945, 264, 291], [312, 944, 296, 291], [648, 970, 267, 264], [929, 945, 314, 290],
	],
	"myths": [
		[10, 13, 290, 281], [324, 8, 293, 286], [640, 18, 295, 276], [945, 8, 309, 282],
		[6, 328, 305, 245], [328, 326, 290, 233], [640, 348, 285, 223], [942, 322, 309, 252],
		[11, 643, 298, 264], [322, 647, 296, 249], [632, 653, 293, 244], [941, 631, 311, 244],
		[11, 955, 297, 259], [323, 948, 299, 229], [633, 971, 303, 236], [940, 934, 314, 277],
	],
	"primal": [
		[10, 9, 291, 281], [319, 17, 299, 276], [639, 41, 278, 244], [940, 14, 311, 273],
		[15, 322, 288, 278], [340, 328, 277, 269], [640, 321, 287, 276], [940, 313, 314, 276],
		[10, 627, 288, 296], [320, 633, 294, 277], [635, 633, 298, 286], [939, 627, 315, 286],
		[11, 948, 299, 291], [313, 954, 309, 276], [633, 943, 296, 285], [939, 944, 315, 301],
	],
	"sky": [
		[10, 56, 290, 219], [339, 11, 281, 269], [654, 89, 239, 201], [940, 21, 305, 272],
		[54, 328, 221, 274], [337, 338, 283, 248], [648, 324, 263, 277], [934, 326, 310, 270],
		[27, 630, 268, 263], [320, 630, 296, 247], [656, 626, 264, 259], [940, 626, 297, 268],
		[40, 948, 265, 272], [330, 943, 281, 283], [645, 960, 247, 279], [909, 948, 340, 283],
	],
	"titans": [
		[7, 8, 303, 277], [321, 12, 302, 274], [639, 7, 293, 280], [945, 12, 303, 276],
		[6, 314, 293, 268], [322, 317, 279, 272], [663, 319, 258, 266], [938, 318, 315, 274],
		[10, 606, 299, 298], [325, 608, 292, 288], [640, 606, 287, 295], [940, 606, 309, 296],
		[7, 917, 301, 316], [320, 912, 300, 306], [635, 911, 291, 314], [937, 911, 317, 319],
	],
	"vault": [
		[11, 11, 285, 283], [314, 11, 300, 288], [640, 7, 288, 295], [948, 24, 299, 270],
		[3, 320, 298, 272], [311, 320, 311, 279], [638, 319, 290, 276], [939, 318, 312, 281],
		[9, 632, 291, 272], [323, 632, 291, 268], [630, 627, 300, 275], [940, 645, 312, 257],
		[12, 942, 287, 284], [316, 945, 293, 267], [627, 940, 303, 293], [944, 940, 309, 286],
	],
	"woods": [
		[60, 65, 201, 208], [346, 82, 260, 184], [666, 122, 230, 150], [944, 61, 296, 213],
		[36, 338, 272, 254], [330, 347, 288, 240], [641, 339, 279, 242], [937, 323, 311, 228],
		[40, 631, 269, 258], [332, 632, 288, 258], [630, 631, 295, 260], [946, 615, 296, 252],
		[27, 949, 256, 264], [322, 961, 287, 239], [634, 928, 287, 284], [938, 920, 304, 296],
	],
}
