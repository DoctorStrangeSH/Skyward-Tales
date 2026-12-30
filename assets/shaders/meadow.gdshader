shader_type canvas_item;

// The cove and the path are in the same world coordinates as the navigation mesh.
uniform vec4 cove[6];
uniform vec2 world_size;
uniform float cart_x;
uniform bool village;

uniform sampler2D sprigs : source_color, filter_nearest;

// Tufts sit in world space with a shared sun direction. A second grid
// breaks up rows of grass without additional draw calls or physics nodes.
vec2 hash2(vec2 cell) {
	vec3 v = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.xx + v.yz) * v.zy);
}

float grass(vec2 p) {
	vec2 cell = floor(p);
	vec2 jitter = hash2(cell);
	vec2 uv = (fract(p) - 0.5 + (jitter - 0.5) * 0.35) * vec2(1.40, 1.65) + 0.5;
	vec4 tip = texture(sprigs, clamp(uv, 0.0, 1.0));
	return tip.a * (0.25 + 0.75 * jitter.x);
}

void fragment() {
	vec2 p = UV * world_size;
	if (village && p.x < cove[5].z && p.y > cove[0].y && p.y < cove[0].w) {
		for (int i = 0; i < 6; i++) {
			vec4 r = cove[i];
			if (all(greaterThanEqual(p, r.xy)) && all(lessThan(p, r.zw))) {
				discard;
			}
		}
	}
	// Realign the short path in the baked meadow with the cart's new doorstep.
	float band = smoothstep(528.0, 563.0, p.y) * (1.0 - smoothstep(601.0, 609.0, p.y));
	float shift = 1.0 - smoothstep(11.0, 25.0, min(abs(p.x - 190.0), abs(p.x - cart_x)));
	vec3 field = COLOR.rgb;
	if (village && band * shift > 0.0) {
		// A fresh bake from the current trails already has grass at the old site.
		vec3 old_site = texture(TEXTURE, vec2(190.0, 585.0) / world_size).rgb;
		if (old_site.r > old_site.g) {
			vec2 previous = UV - vec2((cart_x - 190.0) / world_size.x, 0.0);
			field = mix(field, texture(TEXTURE, previous).rgb, band * shift);
		}
	}
	float leaf = smoothstep(0.01, 0.16, field.g - field.r);
	vec3 meadow = field * vec3(0.98, 0.89, 0.86) + vec3(0.082, 0.050, 0.078);
	vec2 a = p / vec2(13.0, 6.5);
	vec2 b = (p.yx * vec2(0.21, 0.04) + p) / vec2(19.5, 9.0);
	float grain = grass(a) + 0.8 * grass(b);
	float shade = grass(a - vec2(0.048, 0.149));
	meadow += vec3(0.32, 0.23, 0.026) * grain - vec3(0.16, 0.12, 0.04) * shade;
	COLOR.rgb = mix(field, meadow, village ? leaf : leaf * 0.67);
}
