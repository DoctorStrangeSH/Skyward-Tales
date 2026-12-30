shader_type canvas_item;

// The two painted heroes have different source dyes. Keep the shading,
// embroidery and highlights across every frame, including action atlases.
uniform int calling = 0; // blade, ranger, mystic
uniform bool blonde = false;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
varying vec4 light;
varying float height;

void vertex() {
	light = COLOR;
	height = -VERTEX.y;
}

vec3 silk(float value) {
	vec3 dark = vec3(0.16, 0.018, 0.10);
	vec3 mid = vec3(0.78, 0.045, 0.095);
	vec3 high = vec3(1.0, 0.45, 0.21);
	if (calling == 1) {
		dark = vec3(0.013, 0.105, 0.14);
		mid = vec3(0.02, 0.45, 0.29);
		high = vec3(0.16, 0.93, 0.72);
	} else if (calling == 2) {
		dark = vec3(0.092, 0.045, 0.28);
		mid = vec3(0.27, 0.21, 0.76);
		high = vec3(0.42, 0.74, 1.0);
	}
	return mix(mix(dark, mid, smoothstep(0.08, 0.62, value)), high, smoothstep(0.60, 1.0, value));
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 c = tex.rgb;
	float red = min(c.r - c.b, c.r - c.g * 1.95);
	float blue = min(c.b - c.r, c.b - c.g);
	float value = blonde ? c.r * 1.16 : c.b;
	float cape = smoothstep(0.02, 0.15, blonde ? red : blue);
	if (!blonde) {
		cape *= 1.0 - smoothstep(35.0, 40.0, height);
	}
	float gold = smoothstep(0.04, 0.19, c.g - c.b) * smoothstep(0.52, 0.92, c.r);
	float brown = smoothstep(0.01, 0.16, c.r - c.g) * smoothstep(0.01, 0.10, c.g - c.b);
	float steel = 1.0 - smoothstep(0.04, 0.16, max(abs(c.r - c.g), abs(c.b - c.g)));

	// Darken chestnut shadows but put the copper highlights back into the hair.
	if (!blonde) {
		vec3 copper = mix(vec3(0.13, 0.045, 0.076), vec3(0.60, 0.27, 0.135), smoothstep(0.33, 0.63, c.r));
		c = mix(c, copper, brown * (1.0 - smoothstep(0.59, 0.74, c.r)));
	}
	if (calling == 2) {
		// Silver thread, moonlit hair and cold highlights on mail.
		c = mix(c, c.rrr * vec3(0.92, 0.92, 1.05), gold * 0.77);
		c *= mix(vec3(1.0), vec3(0.79, 0.86, 1.17), steel);
	} else if (calling == 1) {
		c *= mix(vec3(1.0), vec3(0.90, 0.68, 0.45), steel);
	} else {
		c *= mix(vec3(1.0), vec3(1.12, 1.04, 0.95), steel);
	}
	c = mix(c, silk(value), cape);
	tex.rgb = clamp((c - 0.4) * 1.10 + 0.41, 0.0, 1.0);
	tex *= light;
	tex.rgb = mix(tex.rgb, flash_color.rgb, flash);
	COLOR = tex;
}
