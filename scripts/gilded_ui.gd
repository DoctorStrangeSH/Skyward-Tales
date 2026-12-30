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
 <stop stop-color="#534268"/><stop offset=".16" stop-color="#282846"/><stop offset=".51" stop-color="#191a34"/>
 <stop offset=".85" stop-color="#111327"/><stop offset="1" stop-color="#301d33"/>
 </linearGradient>
 <linearGradient id="tab" x1="0" y1="0" x2="0" y2="1">
 <stop stop-color="#354465"/><stop offset=".42" stop-color="#1b2648"/><stop offset="1" stop-color="#0e162a"/>
 </linearGradient>
 <linearGradient id="active" x1="0" y1="0" x2="0" y2="1">
 <stop stop-color="#67e0ce"/><stop offset=".13" stop-color="#257880"/>
 <stop offset=".54" stop-color="#164558"/><stop offset="1" stop-color="#142943"/>
 </linearGradient>
 <radialGradient id="gem" cx=".28" cy=".2" r=".82">
 <stop stop-color="#fffbd0"/><stop offset=".19" stop-color="#a7fff5"/><stop offset=".55" stop-color="#1cb9b4"/><stop offset="1" stop-color="#064668"/>
 </radialGradient>
 <radialGradient id="slot" cx=".52" cy=".44" r=".74">
 <stop stop-color="#304368"/><stop offset=".58" stop-color="#1c233e"/><stop offset="1" stop-color="#080c1a"/>
 </radialGradient>
</defs>"""
const FRAME := """
<rect x="1" y="2.4" width="54" height="52.8" rx="6" fill="#060610" fill-opacity=".72"/>
<rect x="1.1" y="1" width="53.8" height="53.8" rx="5.3" fill="url(#ink)" stroke="#2b1322" stroke-width="2"/>
<rect x="1.5" y="1.4" width="53" height="53.2" rx="4.3" fill="none" stroke="url(#gold)" stroke-width="1.45"/>
<rect x="2.85" y="2.7" width="50.3" height="50.5" rx="3.6" fill="none" stroke="#805540" stroke-width=".58"/>
<path d="M12 1.1H44 M12 54.2H44" stroke="#ffedaf" stroke-width=".48"/>
"""
const CORNER := """
<path d="M1 17C.5 10 5 10 3.2 7.9C1.6 6.4 1.4 10.1 3.2 10.3C6.5 10.8 7.7 6.2 6 4.7C3.9 2.8 2.5 5.3 2.4 6.1
C1.3 2.5 4 1.1 6 2C8.5 3.1 9.2 6.5 11.6 4C13.2 2.4 10.3 1.5 10.2 3.3C10 5.5 14.3 1 19 1" stroke="#311522" stroke-width="2.45" fill="none"/>
<path d="M1 17C.5 10 5 10 3.2 7.9C1.6 6.4 1.4 10.1 3.2 10.3C6.5 10.8 7.7 6.2 6 4.7C3.9 2.8 2.5 5.3 2.4 6.1
C1.3 2.5 4 1.1 6 2C8.5 3.1 9.2 6.5 11.6 4C13.2 2.4 10.3 1.5 10.2 3.3C10 5.5 14.3 1 19 1" stroke="url(#gold)" stroke-width="1.4" fill="none"/>
<path d="M3 4Q5 2 7 5 M10.3 2.7Q12.4 1.2 11.7 3.6M1.3 14Q2 12 4 10.6" stroke="#fff3ba" stroke-width=".52" fill="none"/>
<path d="M1 1L4 2.1 6 5.9 2.3 5.1Z" stroke="#512e28" stroke-width=".85" fill="url(#ivory)"/>
<path d="M1.8 2L3.8 2.7 5 5 2.7 4.6Z" fill="url(#gem)"/>
<path d="M5.2 6.4Q8.4 5.8 9.6 8.8Q6.3 9 5.2 6.4 M12.5 4.1Q14 2.2 18 2Q16.4 4.3 12.5 4.1" fill="url(#ivory)"/>
"""
const BUTTON := """
<rect x=".55" y=".7" width="22.9" height="22.8" rx="3.3" fill="url(#tab)" stroke="#665467" stroke-width=".95"/>
<rect x="1.4" y="1.6" width="21.2" height="20.95" rx="2.6" fill="none" stroke="#fff5ce" stroke-opacity=".16" stroke-width=".45"/>
"""
const CELL := """
<rect x=".4" y=".4" width="23.2" height="27.2" rx="3.1" fill="url(#slot)" stroke="#090e1a" stroke-width=".8"/>
<rect x=".9" y=".9" width="22.2" height="26.2" rx="2.5" fill="none" stroke="url(#gold)" stroke-width=".85"/>
<path d="M2 19H22V24Q22 26 20 26H4Q2 26 2 24Z" fill="#0c0b1c" fill-opacity=".87"/>
<path d="M1.2 6V3.3Q1.5 1.3 4 1.2H9 M15 1.2H20Q22.5 1.3 22.8 3.3V6" fill="none" stroke="#ffedac" stroke-width=".6"/>
<path d="M1 22L2 25 6 27H3Q1 27 1 25 M23 22L22 25 18 27H21Q23 27 23 25" fill="url(#gold)"/>
"""
const CREST := """
<path d="M2 8L10 6C15 5 16 7 20 4Q24 -2 28 4C32 7 33 5 38 6L46 8L37 10L32 10Q27 11 24 15Q21 11 16 10L11 10Z" fill="#251729" stroke="#5b3324" stroke-width=".6"/>
<path d="M0 8C8 8 11 3 16 6Q21 9 24 2Q27 9 32 6C37 3 40 8 48 8Q39 9 36 7Q33 6 32 8Q29 10 24 13Q19 10 16 8Q15 6 12 7Q9 9 0 8" fill="url(#gold)"/>
<path d="M6 9Q14 8 19 10L22 13Q16 10 10 10 M42 9Q34 8 29 10L26 13Q32 10 38 10" fill="url(#gold)" stroke="#744127" stroke-width=".3"/>
<path d="M24 .5L30 8 24 15.4 18 8Z" fill="url(#ivory)" stroke="#452439" stroke-width="1"/>
<path d="M24 2.6L28.3 8 24 13.3 19.7 8Z" fill="url(#gem)" stroke="#322635" stroke-width=".8"/>
<path d="M24 4L24 12 20.6 8Z" fill="#95f8ef" fill-opacity=".55"/>
<path d="M22 6L23 4.7 23.2 7Z" fill="#fff9de"/>
"""
const HALO := """
<circle cx="23" cy="23" r="20" fill="none" stroke="#251226" stroke-width="4.4"/>
<circle cx="23" cy="23" r="20" fill="none" stroke="url(#gold)" stroke-width="2.5"/>
<circle cx="23" cy="23" r="18.2" fill="none" stroke="#fddc8d" stroke-width=".5"/>
<circle cx="23" cy="23" r="20.7" fill="none" stroke="url(#ivory)" stroke-width=".52"/>
<path d="M11 41Q2 38 1 29Q4 32 5 33Q4 29 3 26Q8 31 8 36Q10 38 11 41 M35 41Q44 38 45 29Q42 32 41 33Q42 29 43 26Q38 31 38 36Q36 38 35 41" fill="url(#gold)" stroke="#442036" stroke-width=".7"/>
<path d="M2 20Q1 12 9 6L8 10Q4 18 2 20 M44 20Q45 12 37 6L38 10Q42 18 44 20" fill="url(#ivory)" stroke="#523123" stroke-width=".6"/>
<path d="M19 3L23 .4 27 3 23 6.5Z" fill="url(#gem)" stroke="url(#gold)" stroke-width="1.3"/>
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
			var body := FRAME if id == "frame" else FRAME.substr(FRAME.find('<rect x="1.5"'))
			for transform in ["scale(1)", "translate(56 0) scale(-1 1)", "translate(0 56) scale(1 -1)", "translate(56 56) scale(-1 -1)"]:
				body += '<g transform="%s">%s</g>' % [transform, CORNER]
			return _raster(id, 56, 56, body)
		"crest":
			return _raster(id, 48, 16, CREST)
		"halo":
			return _raster(id, 46, 46, HALO)
		"cell":
			return _raster(id, 24, 28, CELL)
		"lit":
			return _raster(id, 24, 28, CELL.replace("#slot", "#active").replace("#gold", "#gem"))
		"button":
			return _raster(id, 24, 24, BUTTON)
		"selected":
			return _raster(id, 24, 24, BUTTON.replace("#tab", "#active").replace("#665467", "url(#gold)"))
		"hover":
			return _raster(id, 24, 24, BUTTON.replace("#665467", "#8defdc"))
	return null

func _draw(canvas_item: RID, rect: Rect2) -> void:
	var image := texture(face)
	if image == null or minf(rect.size.x, rect.size.y) <= 0:
		return
	var edge := 19.0 if face in ["frame", "border"] else 5.0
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
