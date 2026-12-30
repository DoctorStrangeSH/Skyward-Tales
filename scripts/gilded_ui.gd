extends StyleBox

## Hand-drawn ornaments in logical HUD pixels. The three-times raster keeps
## the fine gold wire sharp at 1920 × 1080. The corner caps never stretch.
const SCALE := 3
const DEFINITIONS := """
<defs>
 <linearGradient id="gold" x1="0" y1="0" x2="0.12" y2="1">
 <stop stop-color="#fff5bb"/><stop offset=".19" stop-color="#f8cc77"/><stop offset=".41" stop-color="#a86630"/>
 <stop offset=".59" stop-color="#f7bc5c"/><stop offset=".8" stop-color="#ffe6a1"/><stop offset="1" stop-color="#96572c"/>
 </linearGradient>
 <linearGradient id="ivory" x1="0" y1="0" x2="1" y2=".3">
 <stop stop-color="#a35428"/><stop offset=".38" stop-color="#ffd483"/><stop offset=".49" stop-color="#fff5c3"/>
 <stop offset=".70" stop-color="#ffc666"/><stop offset="1" stop-color="#a36034"/>
 </linearGradient>
 <linearGradient id="ink" x1="0" y1="0" x2="0" y2="1">
 <stop stop-color="#533531"/><stop offset=".13" stop-color="#36222b"/><stop offset=".45" stop-color="#271d28"/>
 <stop offset=".8" stop-color="#251b24"/><stop offset="1" stop-color="#40292c"/>
 </linearGradient>
 <linearGradient id="tab" x1="0" y1="0" x2="0" y2="1">
 <stop stop-color="#704638"/><stop offset=".25" stop-color="#4c3030"/><stop offset="1" stop-color="#281921"/>
 </linearGradient>
 <linearGradient id="active" x1="0" y1="0" x2="0" y2="1">
 <stop stop-color="#c18140"/><stop offset=".23" stop-color="#8f4e2c"/>
 <stop offset=".7" stop-color="#693426"/><stop offset="1" stop-color="#3d2324"/>
 </linearGradient>
 <radialGradient id="gem" cx=".28" cy=".2" r=".82">
 <stop stop-color="#fffbd0"/><stop offset=".19" stop-color="#b9e398"/><stop offset=".55" stop-color="#327553"/><stop offset="1" stop-color="#104035"/>
 </radialGradient>
 <radialGradient id="slot" cx=".50" cy=".58" r=".66">
 <stop stop-color="#352630"/><stop offset=".73" stop-color="#231821"/><stop offset="1" stop-color="#160f19"/>
 </radialGradient>
 <radialGradient id="coin" cx=".37" cy=".3" r=".74">
 <stop stop-color="#ffffba"/><stop offset=".57" stop-color="#ffce3c"/><stop offset="1" stop-color="#ce6617"/>
 </radialGradient>
</defs>"""
const FRAME := """
<rect x=".65" y="1.6" width="54.7" height="54.1" rx="6" fill="#190c11" fill-opacity=".72"/>
<rect x="1.25" y="1.15" width="53.5" height="53.5" rx="5.6" fill="url(#ink)" stroke="#34191a" stroke-width="2.1"/>
"""
const BORDER := """
<rect x="1.65" y="1.55" width="52.7" height="52.7" rx="4.65" fill="none" stroke="url(#gold)" stroke-width="1.37"/>
<rect x="2.85" y="2.75" width="50.3" height="50.3" rx="3.6" fill="none" stroke="#6b4533" stroke-width=".58"/>
<path d="M12 1.16H44 M12 53.94H44" stroke="#ffedaf" stroke-width=".46"/>
"""
# Curled brass wire on the inner edge. Mirror it in all four corners.
const CORNER := """
<path d="M1.5 14Q1 9 2.67 7.6C5.4 5.3 7.5 7.35 6.1 8.6C4.8 9.9 1.45 7 1.67 4.35C1.95 .9 5.5 .4 7.07 2.83C8.6 5.37 5.76 6.9 5.31 5.15C4.82 2.93 8.15 .85 14.4 1.58" fill="none" stroke="#3b1b16" stroke-width="2.6"/>
<path d="M1.5 14Q1 9 2.67 7.6C5.4 5.3 7.5 7.35 6.1 8.6C4.8 9.9 1.45 7 1.67 4.35C1.95 .9 5.5 .4 7.07 2.83C8.6 5.37 5.76 6.9 5.31 5.15C4.82 2.93 8.15 .85 14.4 1.58" fill="none" stroke="url(#gold)" stroke-width="1.45"/>
<path d="M1.5 5Q2 .6 5.85 1.9 M3.1 7Q5.3 5.6 6.35 7.55 M6 3.5Q8 1.12 14.4 1.2" stroke="#fff9cd" fill="none" stroke-width=".6"/>
<path d="M7.8 4.9Q9.6 2.6 14 2.2Q11.4 4.6 7.8 4.9" fill="url(#ivory)"/>
"""
const BUTTON := """
<rect x=".55" y=".7" width="22.9" height="22.8" rx="2.35" fill="url(#tab)" stroke="#896548" stroke-width=".95"/>
<rect x="1.4" y="1.6" width="21.2" height="20.95" rx="1.7" fill="none" stroke="#fff5ce" stroke-opacity=".14" stroke-width=".45"/>
"""
const CELL := """
<rect x=".45" y=".52" width="27.1" height="27" rx="1.4" fill="url(#slot)" stroke="#180f15" stroke-width=".9"/>
<rect x=".85" y=".8" width="26.3" height="26.3" rx="1.2" fill="none" stroke="#ad805d" stroke-width=".74"/>
<path d="M1.7 .94H26M1.7 27H26" fill="none" stroke="#ecc692" stroke-width=".35"/>
"""
const CREST := """
<path d="M0 8Q5 8 8 6C13 3 14 9 17 7Q20 5 24 1Q28 5 31 7C34 9 35 3 40 6Q43 8 48 8Q40 11 36 8Q32 8 31 10L24 15L17 10Q16 8 12 8Q8 11 0 8" stroke="#4d2819" stroke-width="1.8" fill="url(#gold)"/>
<path d="M24 .5Q28 3 30 8Q29 12 24 15.4Q19 12 18 8Q20 3 24 .5Z" fill="url(#ivory)" stroke="#4d241e" stroke-width="1.2"/>
<path d="M24 2.6L28.3 8 24 13.3 19.7 8Z" fill="url(#gem)" stroke="#352316" stroke-width=".8"/>
<path d="M24 4L24 12 20.6 8Z" fill="#d2efa2" fill-opacity=".44"/>
<path d="M22 6L23 4.7 23.2 7Z" fill="#fff9de"/>
"""
const HALO := """
<circle cx="23" cy="23" r="20" fill="url(#slot)" stroke="#261419" stroke-width="4.8"/>
<circle cx="23" cy="23" r="20" fill="none" stroke="url(#gold)" stroke-width="2.45"/>
<circle cx="23" cy="23" r="18.2" fill="none" stroke="#8e5635" stroke-width=".5"/>
<circle cx="23" cy="23" r="20.66" fill="none" stroke="#fff8c5" stroke-width=".67"/>
"""
const FLOURISH := """
<path d="M5 0Q5 3 2 5Q-1 8 3 10Q-1 13 3 16Q5 17 5 20" fill="#301b1d" stroke="#351918" stroke-width="2.6"/>
<path d="M5 0Q5 3 2 5C-1 7 3 11 4 8Q5 6 3.2 6.9 M4 8L4.9 10L4 12 M5 20Q5 17 2 15C-1 13 3 9 4 12Q5 14 3.2 13.1" fill="none" stroke="url(#gold)" stroke-width="1.5"/>
<path d="M1.3 6L4.4 3 M1.3 12.7L2.4 11.6" stroke="#fff9cd" stroke-width=".66"/>
"""
const COIN := """
<circle cx="6" cy="6" r="5.23" stroke="#4e2b14" stroke-width="1.6" fill="url(#coin)"/>
<circle cx="6" cy="6" r="4.61" stroke="#ffcb5c" stroke-width="1" fill="none"/>
<circle cx="6" cy="6" r="3.67" stroke="#c57a20" stroke-width=".43" fill="none"/>
<path d="M1.48 6A4.55 4.55 0 0 1 7.7 1.7M7.7 9.95L9.1 9" fill="none" stroke="#ffffc2" stroke-width=".86"/>
"""
static var _images: Dictionary = {}
var face := "frame"

static func _raster(id: String, width: int, height: int, body: String) -> Texture2D:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">' % [width, height, width, height]
	var image := Image.new()
	var result := image.load_svg_from_string(svg + DEFINITIONS + body + "</svg>", SCALE)
	if result != OK:
		push_error("Cannot rasterize HUD ornament " + id)
		return null
	var texture := ImageTexture.create_from_image(image)
	_images[id] = texture
	return texture

static func texture(id: String) -> Texture2D:
	if _images.has(id):
		return _images[id]
	match id:
		"frame", "border":
			var body := FRAME + BORDER if id == "frame" else BORDER
			for transform in ["scale(1)", "translate(56 0) scale(-1 1)", "translate(0 56) scale(1 -1)", "translate(56 56) scale(-1 -1)"]:
				body += '<g transform="%s">%s</g>' % [transform, CORNER]
			return _raster(id, 56, 56, body)
		"flourish":
			return _raster(id, 7, 20, FLOURISH)
		"coin":
			return _raster(id, 12, 12, COIN)
		"crest":
			return _raster(id, 48, 16, CREST)
		"halo":
			return _raster(id, 46, 46, HALO)
		"cell":
			return _raster(id, 28, 28, CELL)
		"lit":
			return _raster(id, 28, 28, CELL.replace("#slot", "#active").replace("#ad805d", "#ffe191"))
		"button":
			return _raster(id, 24, 24, BUTTON)
		"selected":
			return _raster(id, 24, 24, BUTTON.replace("#tab", "#active").replace("#896548", "url(#gold)"))
		"hover":
			return _raster(id, 24, 24, BUTTON.replace("#896548", "#ffd898"))
	return null

func _draw(canvas_item: RID, rect: Rect2) -> void:
	var image := texture(face)
	if image == null or minf(rect.size.x, rect.size.y) <= 0:
		return
	var edge := 15.0 if face in ["frame", "border"] else 5.0
	var corner := minf(edge, 0.5 * minf(rect.size.x, rect.size.y))
	var span := image.get_width()
	var src := [0.0, edge * SCALE, span - edge * SCALE, float(span)]
	var x := [rect.position.x, rect.position.x + corner, rect.end.x - corner, rect.end.x]
	var y := [rect.position.y, rect.position.y + corner, rect.end.y - corner, rect.end.y]
	for row in 3:
		for col in 3:
			if face == "border" and row == 1 and col == 1:
				continue
			var segment := Rect2(x[col], y[row], x[col + 1] - x[col], y[row + 1] - y[row])
			if not segment.has_area():
				continue
			var sample := Rect2(src[col], src[row], src[col + 1] - src[col], src[row + 1] - src[row])
			RenderingServer.canvas_item_add_texture_rect_region(canvas_item, segment, image.get_rid(), sample, Color.WHITE, false, true)
