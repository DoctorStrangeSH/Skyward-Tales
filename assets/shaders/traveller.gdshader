shader_type canvas_item;

// The two painted heroes have different source dyes. Keep the shading,
// embroidery and highlights across every frame, including action atlases.
uniform int calling = 0; // blade, ranger, mystic
uniform bool blonde = false;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform sampler2D idle_loop : source_color, filter_linear, repeat_disable;
uniform sampler2D run_loop : source_color, filter_linear, repeat_disable;
// x = facing, y/z = fractional idle/run frame, w = weight on running feet
uniform vec4 gait;
uniform vec4 axes = vec4(1, 0, 0, 1);
uniform vec2 pivot;
uniform vec2 lean;
uniform vec2 shoulders;
uniform vec2 hem;
varying vec4 light;
varying vec2 cell;

void vertex() {
	light = COLOR;
	cell = VERTEX;
	VERTEX = mat2(axes.xy, axes.zw) * cell + pivot;
}

// Blend adjacent instants in premultiplied colour. Shape the alpha curve
// so the moving edge of a boot never turns into two transparent boots.
vec4 step_color(vec4 a, vec4 b, float weight) {
	float opacity = mix(a.a, b.a, weight);
	vec3 value = mix(a.rgb * a.a, b.rgb * b.a, weight) / max(0.001, opacity);
	return vec4(value, mix(opacity, smoothstep(0.18, 0.82, opacity), 0.56));
}

vec4 cycle(sampler2D atlas, vec2 point, float frame, float count) {
	vec2 p = (point + vec2(64.0, 108.0)) / 128.0;
	p = clamp(p, vec2(0.006), vec2(0.994));
	vec2 scale = vec2(count, 8.0);
	vec2 first = vec2(floor(frame), gait.x);
	vec2 next = vec2(mod(first.x + 1.0, count), gait.x);
	return step_color(texture(atlas, (p + first) / scale),
		texture(atlas, (p + next) / scale), smoothstep(0.0, 1.0, fract(frame)));
}

vec4 body(vec2 p) {
	// The supporting boot stays at ground level. Carry the chest and hair
	// over it, with a delayed response at the outer hem of the cape.
	float torso = smoothstep(10.0, 39.0, -p.y);
	p -= shoulders * torso;
	float cloth = smoothstep(6.0, 23.0, abs(p.x))
		* (1.0 - smoothstep(21.0, 38.0, -p.y));
	p.x -= cloth * hem.x;
	p.y -= cloth * hem.y * sin(0.12 * p.x);
	vec2 shift = lean * torso;
	if (gait.w < 0.002) {
		return cycle(idle_loop, p, gait.y, 8.0);
	}
	if (gait.w > 0.998) {
		return cycle(run_loop, p, gait.z, 9.0);
	}
	// Align the two head anchors before switching from rest to a stride.
	vec4 idle = cycle(idle_loop, p - shift * gait.w, gait.y, 8.0);
	vec4 run = cycle(run_loop, p + shift * (1.0 - gait.w), gait.z, 9.0);
	return step_color(idle, run, gait.w);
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
	vec4 tex = body(cell);
	float height = -cell.y;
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
