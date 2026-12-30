shader_type canvas_item;

// The owner's six standalone full-body illustrations. The DirectionalSprite
// still supplies facing and pace, independent of the frame on the base sheet.
uniform sampler2D figure : source_color, filter_linear, repeat_disable;
uniform vec2 cell;
uniform vec2 foot;
uniform vec2 size;
uniform int cut = -1;
uniform vec4 dye : source_color;
uniform vec4 hair : source_color = vec4(0.0);
uniform bool red_hood;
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

// Painted material masks. Shift only the relevant garment, preserving
// the faces, leather gloves, metalwork, and tiny embroidered gold edges.
float cloth(vec2 p, vec3 c) {
	float cool = smoothstep(0.01, 0.075, c.b - c.r);
	float warm = smoothstep(0.04, 0.18, c.r - c.g * 1.65);
	float rich = smoothstep(0.10, 0.27, max(max(c.r, c.g), c.b));
	float torso = smoothstep(0.34, 0.42, p.y) * (1.0 - smoothstep(0.78, 0.88, p.y));
	if (cut == 0) { // smith's apron
		float apron = 1.0 - smoothstep(0.19, 0.28, abs(p.x - 0.5));
		return torso * apron * (1.0 - smoothstep(0.65, 0.86, c.r));
	}
	if (cut == 1 || cut == 2) { // watch cloak and merchant waistcoat
		float beret = (1.0 - smoothstep(0.18, 0.23, p.y)) * smoothstep(0.22, 0.44, c.r - c.b);
		return cut == 2 ? max(beret, torso * cool) : torso * cool;
	}
	if (cut == 3) { // herb gatherer's wrap
		return torso * smoothstep(0.0, 0.12, c.g - max(c.b, c.r * 0.82));
	}
	if (cut == 4) { // scholar's robes
		return rich * torso * warm;
	}
	// The hood continues above the shoulders. Protect hair and skin.
	float rim = smoothstep(0.17, 0.31, abs(p.x - 0.5));
	float hood = 1.0 - smoothstep(0.12, 0.25, p.y);
	return rich * warm * max(torso, max(rim, hood));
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
	vec2 resolution = vec2(textureSize(figure, 0));
	vec2 grid = p * resolution - 0.5;
	grid = floor(grid) + smoothstep(vec2(0.13), vec2(0.87), fract(grid));
	vec4 pixel = texture(figure, (grid + 0.5) / resolution);
	if (red_hood) {
		float red = smoothstep(0.03, 0.20, pixel.r - 1.75 * pixel.g);
		pixel.rgb *= mix(vec3(1.0), vec3(1.20, 0.84, 0.88), red);
		// Protect the red edges and gold clasps when darkening the boots.
		float leather = smoothstep(0.63, 0.84, p.y) * (1.0 - red);
		pixel.rgb *= mix(vec3(1.0), vec3(0.52, 0.60, 0.86), leather);
	}
	if (cut >= 0) {
		float mask = cloth(p, pixel.rgb);
		float lightness = max(max(pixel.r, pixel.g), pixel.b);
		float mid = cut == 5 ? 0.86 : ((cut == 1 || cut == 2) ? 0.40 : 0.54);
		if (cut == 2 && p.y < 0.3) {
			mid = 0.8;
		}
		vec3 fabric = mix(vec3(0.09, 0.055, 0.14), dye.rgb, clamp(lightness / mid, 0.0, 1.0));
		fabric += max(lightness - mid, 0.0) * 0.62;
		pixel.rgb = mix(pixel.rgb, fabric, mask);
		if (hair.a > 0.0) {
			float fringe = cut == 4 ? 0.17 : 0.20;
			float edge = smoothstep(0.08, 0.16, abs(p.x - 0.5));
			float roots = 1.0 - smoothstep(fringe, fringe + 0.04, p.y - edge * 0.07);
			// The scholar holds the crystal tip of a staff beside his fringe.
			if (cut == 4) {
				roots *= smoothstep(0.21, 0.29, p.x);
			}
			float shade = 0.43 + 0.83 * lightness * lightness;
			pixel.rgb = mix(pixel.rgb, pixel.rgb * hair.rgb * shade, roots);
		}
	}
	pixel.rgb = clamp((pixel.rgb - 0.4) * 1.09 + 0.41, 0.0, 1.0);
	pixel.a = smoothstep(0.14, 0.83, pixel.a);
	COLOR = pixel * light;
}
