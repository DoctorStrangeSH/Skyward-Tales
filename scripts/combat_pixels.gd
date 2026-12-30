extends RefCounted

## Small, shared pixel sprites. All effects are painted once into a single
## sheet, including the soft falloff of a spark. No per-frame image edits.
const PALETTE := {
	"d": Color("321b31"), "r": Color("892d39"), "e": Color("da4023"),
	"o": Color("ff8422"), "g": Color("ffc741"), "y": Color("fff48c"),
	"w": Color("fffef3"), "a": Color("843f27"), "k": Color("ce8948"),
	"u": Color("235746"), "h": Color("4a8f2f"), "l": Color("9eda26"),
	"m": Color("ddff79"), "t": Color("46dbc5"), "s": Color("207bad"),
	"b": Color("44c2fa"), "i": Color("b5faff"), "n": Color("35346b"),
	"v": Color("763eba"), "p": Color("cd91ff"), "j": Color("ffd8ff"),
	"c": Color("e9c29b"), "z": Color("876563"), "x": Color("524050"),
}
const STAMPS := {
	# Two temperatures along the same trail, plus a brass bar finial.
	"coal": [".oee.", "eygor", "reeed", ".rdd."],
	"ember": [".ogo.", "gywyk", "eogoa", ".raa."],
	"finial": ["..d..", ".dgd.", "dgykd", ".dad.", "..d.."],
	"leaf": [
		".........lhh", ".......hlmlu", "....hhllmllu", "...hllymlhu.", "..hlmmlhhu..",
		".hhmlhhhu...", ".hmhhhhhu...", ".huuuuu.....", "u...........",
	],
	"sap": ["..hhh..", ".hmllh.", "hwwmlhu", "hmllhhu", "hllhhhu", ".hhuuu.", "..uuu.."],
	"tide": [
		"....iiw..", "..iwbiwi.", ".iwi.bis.", ".ibs..s..", "iib......",
		"wb.s...i.", "ibbs..wi.", "sbiiiiib.", ".ssbbbs..",
	],
	"wind": [".....iwwi.", "...iwitti.", "..iwt..wi.", ".iwtu..t..", ".it.......", ".it..i....", "..iwti....", "...tt....."],
	"stone": [
		".....xzz..", "...xzcccx.", "..xcwczzx.", ".xccczxzx.", ".xczczxzx.",
		"xzczzxxzx.", "xzzzzxxzxx", ".xzzzxxxx.", "..xxxxxx..",
	],
	"echo": [
		"......i.", ".....iws", "....iwis", "...iwiis", "..iwibbs", ".iwibbsn",
		".iiibbsn", ".ibbbssn", ".ibbssn.", ".sbssn..", "..nsn...", "...n....",
	],
	"bone": [
		"....z..", "...cwz.", "...wc.z", "..cwcz.", "..cwcz.", "..wccz.",
		".cwczz.", ".cwczz.", ".cczxx.", "czzxx..", "zxx....",
	],
	"fire": [
		"......e....", ".....oo....", "....eoe....", "....ooe....", ".e..ogo....",
		".oe.ogo..e.", ".oeogygo.o.", ".eogyygooe.", "eoggygygoe.", "eogyyoyggoe",
		"eogywygggoe", "eogwwwyygoe", ".eoywwygoe.", "..eooyooe..", "...eeeee...",
	],
	"flicker": [
		".....o.....", ".....ee....", ".....eo....", "....eooe...", "....eoge.e.",
		"...eoggo.o.", ".eeoggyooe.", ".ooggyyooe.", ".eogywygooe", "eogyywyygoe",
		"eogywywygoe", "eoywwwwygoe", ".eogywygoe.", "..eoggooe..", "...eeeee...",
	],
	"gold": [".akkk.", "kyyygk", "aywggk", "aygggk", "kyggok", ".aaak."],
	"spark": [".....i.", "....iw.", "...iwn.", "..iwn..", ".iwwwi.", "...iwn.", "...wn..", "..wn...", ".in...."],
	"void": ["....p....", "...vp....", "...pj..v.", ".v.pwp.v.", ".vpjwppv.", "npjwwwjpn", "nvpwjppvn", ".vvppvvn.", "..nnnnn.."],
	"star": ["...g...", "...y...", "..gwg..", "gywwwyg", "..gwg..", "...y...", "...g..."],
	"sky": ["...b...", "...i...", "..bwb..", "biwwwib", "..bwb..", "...i...", "...b..."],
	"jaw": [
		"......dddddddddddd......",
		"....ddiwiwiwiwiwiidd....",
		"...diibbbbbbbbbbbbiiid..",
		"..dsbibnibiinibnibbsnd..",
		".dsbndbn.ibn.ibn.ibn.sd.",
		".dknd.n..in...n..n..dnk.",
		"dkgad....n..........dakd",
		".ddd................ddd.",
	],
	"trigger": [
		".........dddddd.........",
		"........dgyyyykd........",
		".dddddddagykkygaddddddd.",
		"dkggggggkywiiygkggggggkd",
		"dkaaaaaakyiitygkaaaaaakd",
		".dddddddaggkkggaddddddd.",
		"........daakkkad........",
		".........dddddd.........",
	],
	"arrow": [
		"..............n.....", "sbbi..........sib...", ".sibb..kk.....kiwi..",
		"..ckwwwwcccccgywiws.", ".sbaaaaaaaaakgbib...", "ss............ns....", "..............n.....",
	],
}
static var _sheet: ImageTexture
static var _source: Dictionary[String, Rect2] = {}

# Clean exports use Godot's default 2D import settings. Build the small
# spell levels once even when the editor has not generated mipmaps.
static var _effects := {}

static func effect(source: Texture2D) -> Texture2D:
	if _effects.has(source):
		return _effects[source]
	var pixels := source.get_image() if DisplayServer.get_name() != "headless" else null
	var result := source
	if pixels != null and not pixels.has_mipmaps():
		if pixels.is_compressed():
			pixels.decompress()
		pixels.generate_mipmaps()
		result = ImageTexture.create_from_image(pixels)
	_effects[source] = result
	return result

static func _prepare() -> void:
	var image := Image.create(256, 128, false, Image.FORMAT_RGBA8)
	var cell := 0
	for key: String in STAMPS:
		var rows: Array = STAMPS[key]
		var at := Vector2i(cell % 8, cell >> 3) * Vector2i(32, 18)
		var width := 0
		for row: int in rows.size():
			var art: String = rows[row]
			width = maxi(width, art.length())
			for column: int in art.length():
				if art[column] != ".":
					image.set_pixel(at.x + column, at.y + row, PALETTE[art[column]])
		_source[key] = Rect2(at, Vector2(width, rows.size()))
		cell += 1
	for y in 32:
		for x in 32:
			var distance := Vector2(x - 15.5, y - 15.5).length() / 16.0
			image.set_pixel(x, y + 96, Color(Color.WHITE, pow(1.0 - minf(1.0, distance), 2)))
	_sheet = ImageTexture.create_from_image(image)

static func stamp(c: CanvasItem, name: String, at: Vector2, scale: float = 1.0, opacity: float = 1.0, flip := false) -> void:
	if _sheet == null:
		_prepare()
	var source := _source[name]
	var size := source.size * scale
	var target := Rect2((at - size * 0.5).snapped(Vector2(0.5, 0.5)), size)
	if flip:
		target.size.x *= -1
	c.draw_texture_rect_region(_sheet, target, source, Color(Color.WHITE, opacity))

static func glow(c: CanvasItem, at: Vector2, width: float, color: Color, flatten := 1.0) -> void:
	if _sheet == null:
		_prepare()
	var size := Vector2(width, width * flatten)
	c.draw_texture_rect_region(_sheet, Rect2(at - size * 0.5, size), Rect2(0, 96, 32, 32), color)

## A slim glass bar and a delayed chip of previous health, in world units.
static func bar(c: CanvasItem, at: Vector2, width: float, value: float, base: Color, glint: Color, chip := 0.0) -> void:
	var track := Rect2((at - Vector2(width * 0.5, 1.0)).round(), Vector2(width, 2))
	c.draw_rect(track.grow(1.0), Color("2a1b29"))
	c.draw_rect(track.grow(0.5), Color("86573b"))
	c.draw_rect(track, Color("371e30"))
	var fill := track
	if chip > value:
		fill.size.x = ceilf(width * chip)
		c.draw_rect(fill, Color("ffd28b"))
	fill.size.x = ceilf(width * value)
	c.draw_rect(fill, base)
	fill.size.y = 0.75
	c.draw_rect(fill, glint)
	for side: int in [-1, 1]:
		stamp(c, "finial", at + Vector2.RIGHT * side * (width * 0.5 + 0.5), 1.0)

## A few sparks shear away from the head of a projectile. The distance
## already travelled caps the tail, so nothing shines behind the caster.
static func wake(c: CanvasItem, at: Vector2, axis: Vector2, distance: float, color: Color, mark: String) -> void:
	var extent := minf(31, distance)
	glow(c, at, 25.0, Color(color, 0.81))
	if extent < 4:
		return
	for i in 7:
		var t := fposmod(i * 0.29 + distance * 0.013, 1.0)
		var spread := sin(i * 4.5 + t * 1.8) * (1.7 + 4.3 * t)
		var point := at - axis * (t * extent) + axis.orthogonal() * spread
		var strength := 1.0 - t * t
		glow(c, point, 10.5, Color(color, 0.61 * strength))
		stamp(c, mark, point, (0.63 - 0.29 * t) * (1.0 if i % 2 == 0 else 0.74), strength, i % 2 == 0)

## One branching bolt shared by chain magic and the lightning orb. Rotate
## its painted length between the actual struck bodies, then let it fade.
static func flash(parent: Node, origin: Vector2, target: Vector2) -> void:
	var span := origin.distance_to(target)
	if span < 1:
		return
	var bolt := Sprite2D.new()
	bolt.top_level = true
	bolt.z_index = 31
	bolt.texture = effect(preload("res://assets/world_hd/vfx/lightning.png"))
	bolt.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bolt.position = (origin + target) * 0.5
	bolt.rotation = (target - origin).angle() - PI * 0.5
	bolt.scale = Vector2(minf(span * 0.77, 29.0), span) / bolt.texture.get_size()
	parent.add_child(bolt)
	var tween := bolt.create_tween()
	tween.tween_property(bolt, "modulate:a", 0.0, 0.2)
	tween.tween_callback(bolt.queue_free)
