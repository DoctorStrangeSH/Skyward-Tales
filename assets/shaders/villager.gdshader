shader_type canvas_item;

// The owner's six standalone full-body illustrations. The DirectionalSprite
// still supplies facing and pace, independent of the frame on the base sheet.
uniform sampler2D figure : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 cell;
uniform vec2 foot;
uniform vec2 size;
uniform int coat;
uniform float look;
uniform float stride;
uniform float breath;
varying vec2 local_uv;
varying vec4 light;

void vertex() {
	local_uv = VERTEX / cell + foot;
	light = COLOR;
	VERTEX = (local_uv - vec2(0.5, 0.98)) * size;
}

void fragment() {
	vec2 p = local_uv;
	float ankle = smoothstep(0.74, 0.94, p.y);
	float boot = p.x < 0.5 ? -1.0 : 1.0;
	// Alternate the planted foot. The lifted boot swings forward, with the
	// centre of weight passing over the supporting leg.
	float lift = max(0.0, boot * stride);
	p.y += ankle * lift * 0.068;
	p.x -= ankle * lift * look * 0.081;
	p.x += (1.0 - ankle) * (stride * 0.029 - look * 0.043 * (1.0 - p.y));
	p.y += (1.0 - p.y) * (abs(stride) * 0.027 + breath * 0.017);
	if (look < 0.0) {
		p.x = 1.0 - p.x;
	}
	vec4 pixel = texture(figure, p);
	// A second colourway for shared outfits, leaving faces untouched.
	if (coat != 0 && p.y > 0.40) {
		float fabric = smoothstep(0.40, 0.48, p.y);
		vec3 dye = coat == 1 ? pixel.grb * vec3(0.84, 0.86, 0.99) : pixel.rbg * vec3(1.0, 0.84, 0.88);
		if (coat == 3) {
			// Toren wears dark pine among copper buckles and brown bracers.
			// Restrict the dye to the apron and keep both forearms warm.
			float edge = abs(p.x - 0.5);
			fabric *= 1.0 - smoothstep(0.19, 0.27, edge);
			fabric *= 1.0 - smoothstep(0.79, 0.83, p.y);
			fabric *= 1.0 - smoothstep(0.65, 0.86, pixel.r);
			dye = pixel.grr * vec3(0.48, 0.70, 0.52);
		}
		pixel.rgb = mix(pixel.rgb, dye, fabric);
	}
	COLOR = pixel * light;
}
