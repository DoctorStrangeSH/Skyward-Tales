shader_type canvas_item;

// Shallow ford above the waterfall. World units keep the pebbles and
// ripples the same size as the bank art when the inspector dimensions change.
uniform vec2 extent;
uniform float stream_width;
uniform float clock;
uniform vec4 water_tint : source_color = vec4(0.9, 0.98, 1.0, 1.0);

float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float field(vec2 p) {
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	vec2 i = floor(p);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = floor(UV * extent * 2.0) * 0.5;
	float t = UV.y;
	float head = 1.0 - smoothstep(0.06, 0.38, t);
	float lip = smoothstep(0.69, 1.0, t);
	float bend = sin(t * TAU) * (1.0 - head) * (1.0 - lip) * stream_width * 0.20;
	float x = p.x - extent.x * 0.5 - bend;
	float half_width = (0.32 + 0.38 * head + 0.18 * lip) * stream_width;
	float grit = field(p / 2.5);
	float rock = field(p / vec2(9.0, 14.0));
	float rough = (rock - 0.5) * 10.0 + (grit - 0.5) * 3.0;
	float bank = half_width - abs(x) + rough * (1.0 - lip);
	float shallow = 1.0 - smoothstep(0.0, min(half_width, 16.0), bank);
	float current = t * t * 0.5 + shallow * 0.55 + rock * 0.14;
	vec3 water = mix(vec3(0.12, 0.21, 0.275), vec3(0.30, 0.59, 0.62),
		(1.0 - head) * (0.23 + current));
	water += vec3(grit - 0.5) * (0.04 + shallow * 0.10) * (1.0 - head);
	// A broken reflection, running downstream on the same clock as the drop.
	float crest = sin(p.y * 0.51 + 3.6 * rock - TAU * clock * 0.5);
	float glint = smoothstep(0.90, 1.0, crest) * smoothstep(0.5, 0.78, field(p / vec2(8.0, 3.0)));
	water += (vec3(0.32, 0.37, 0.36) * glint + vec3(0.04, 0.05, 0.04) * crest) * (1.0 - head);
	water = mix(water, vec3(0.60, 0.76, 0.81) + vec3(glint * 0.20), smoothstep(0.91, 1.0, t));
	vec3 stones = mix(vec3(0.18, 0.14, 0.16), vec3(0.49, 0.43, 0.35), grit * 0.7 + rock * 0.3);
	vec3 rgb = mix(stones, water * water_tint.rgb, smoothstep(-1.0, 1.0, bank));
	float alpha = smoothstep(-6.0, -2.0 + head * 9.0, bank) * smoothstep(0.0, 0.12, t);
	COLOR = vec4(rgb, alpha * water_tint.a);
}
