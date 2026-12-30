shader_type canvas_item;

// The two painted heroes have different source dyes. Keep the shading,
// embroidery and highlights across every frame, including action atlases.
uniform int calling = 0; // blade, ranger, mystic
uniform bool blonde = false;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform sampler2D idle_loop : source_color, filter_linear, repeat_disable;
uniform sampler2D run_loop : source_color, filter_linear, repeat_disable;
uniform sampler2D traveller : source_color, filter_linear, repeat_disable;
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

// Each pose is 48 × 80, centred at the boots. A short transition between
// texel centres keeps the outline crisp at fractional camera magnifications.
vec4 facing_at(vec2 p) {
	vec2 texel = p + vec2(gait.x * 48.0 + 23.5, 75.5);
	texel = floor(texel) + smoothstep(vec2(0.13), vec2(0.87), fract(texel));
	vec4 c = texture(traveller, (texel + 0.5) / vec2(384.0, 80.0));
	c.a *= step(abs(p.x), 23.0) * step(p.y, 3.0) * step(-p.y, 75.0);
	return c;
}

vec4 boot(vec2 p, vec2 facing, vec2 phase, float side) {
	// The supporting boot moves opposite the stride. The free knee swings
	// forward and bends before the toes meet the ground.
	float toe = smoothstep(-16.5, -4.5, p.y);
	float high = max(phase.y * side, 0.0);
	float reach = side * phase.x;
	vec2 stride = facing * vec2(9.4, 2.4) * reach;
	stride.y -= high * 4.0;
	p -= stride * toe * gait.w;
	p.x -= facing.x * high * gait.w * 2.5 * sin(toe * PI);
	vec4 pixel = facing_at(p);
	if (abs(facing.x) < 0.95) {
		// In the diagonal paintings the nearer toe crosses the centre
		// line. Split there instead of leaving a sliver on the far foot.
		float split = 2.0 * facing.x * sign(facing.y);
		if (facing.y > 0.0) {
			split *= mix(0.28, 1.0, smoothstep(-10.0, -7.0, p.y));
		}
		pixel.a *= step(0.0, (p.x - split) * side);
	} else if (side * facing.x < 0.0) {
		// In profile the far foot is hidden at rest.
		pixel.rgb *= 0.68;
	}
	pixel.a *= 1.0 - smoothstep(13.0, 14.0, abs(p.x));
	return pixel;
}

vec4 travelling_body(vec2 p) {
	float angle = gait.x * PI * 0.25;
	vec2 facing = vec2(sin(angle), cos(angle));
	float beat = gait.z * TAU / 9.0;
	vec2 phase = vec2(sin(beat), cos(beat));
	float upper = smoothstep(10.0, 39.0, -p.y);
	vec2 top = p - shoulders * upper;
	top.x -= facing.x * upper * gait.w * 3.0;
	// A small counter-swing in the arms and independent motion along the
	// mantle hem. Hair, eyes and the gold edging keep their painted shape.
	float glove = smoothstep(9.0, 15.0, abs(top.x)) * (1.0 - smoothstep(20.0, 31.0, -top.y));
	top.y -= gait.w * glove * sign(top.x) * phase.x * 2.5;
	float cloth = smoothstep(4.0, 16.0, abs(top.x)) * smoothstep(10.0, 20.0, -top.y)
		* (1.0 - smoothstep(25.0, 38.0, -top.y));
	top.x -= cloth * hem.x * 0.47;
	top.y -= cloth * hem.y * 0.56;
	vec4 pixel = facing_at(top);
	if (gait.w > 0.002 && p.y > -17.0) {
		float near_side = facing.x < -0.5 ? -1.0 : 1.0;
		vec4 back = boot(p, facing, phase, -near_side);
		vec4 front = boot(p, facing, phase, near_side);
		vec4 legs = mix(back, front, front.a);
		legs.a = max(back.a, front.a);
		pixel = mix(pixel, legs, smoothstep(-17.0, -14.0, p.y));
	}
	return pixel;
}

vec3 silk(float value) {
	vec3 dark = vec3(0.025, 0.043, 0.12);
	vec3 mid = vec3(0.064, 0.17, 0.39);
	vec3 high = vec3(0.17, 0.37, 0.66);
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
	vec4 tex = blonde ? body(cell) : travelling_body(cell);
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
	float steel = 1.0 - smoothstep(0.04, 0.16, max(abs(c.r - c.g), abs(c.b - c.g)));

	// Warm dark hair, midnight-blue boots and a narrow line of honey gold.
	if (!blonde) {
		float hair = smoothstep(34.0, 47.0, height) * (1.0 - smoothstep(0.64, 0.90, c.r));
		c *= mix(vec3(1.0), vec3(0.75, 0.70, 0.76), hair);
		c *= mix(vec3(0.40, 0.46, 0.68), vec3(1.0), smoothstep(8.0, 26.0, height));
		gold *= 1.0 - smoothstep(33.0, 37.0, height);
		value = min(c.b * 1.14, 1.0);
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
	tex.rgb = clamp((c - 0.4) * 1.09 + 0.41, 0.0, 1.0);
	tex.a = smoothstep(0.14, 0.83, tex.a);
	tex *= light;
	tex.rgb = mix(tex.rgb, flash_color.rgb, flash);
	COLOR = tex;
}
