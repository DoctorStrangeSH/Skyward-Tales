shader_type canvas_item;

// Final pass below the HUD. A single seamless field gives the moving gaps
// between clouds and the much narrower shafts cast through them.
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform sampler2D clouds : repeat_enable, filter_linear;
uniform vec2 world_start;
uniform vec2 world_size;
uniform float sun = 0.0;
uniform float saturation = 0.936;
uniform float contrast = 1.047;
uniform float vignette = 0.063;
uniform float strength = 1.0;

void fragment() {
	vec3 source = texture(screen, SCREEN_UV).rgb;
	float l = dot(source, vec3(0.299, 0.587, 0.114));
	float light = smoothstep(0.12, 0.74, l);
	vec3 c = mix(vec3(l), source, saturation);
	c = (c - 0.44) * contrast + 0.44;

	// Cool bounce light keeps detail in the shade. Preserve warm roof tiles,
	// window lights and the painted points of light on the crowns.
	c += vec3(0.023, 0.04, 0.074) * (1.0 - light);
	c *= mix(vec3(0.87, 0.97, 1.04), vec3(1.055, 1.02, 0.95), light);
	if (sun > 0.0) {
		vec2 world = world_start + SCREEN_UV * world_size;
		float gap = smoothstep(0.27, 0.72, texture(clouds, world / vec2(1160.0, 780.0)).r);
		vec2 beam_uv = vec2((world.x - 0.62 * world.y) / 300.0, world.y / 5000.0);
		float shaft = smoothstep(0.44, 0.74, texture(clouds, beam_uv).r);
		float leaf = smoothstep(0.0, 0.22, source.g - max(source.r, source.b));
		c += leaf * sun * vec3(0.015, 0.028, 0.044);
		c *= mix(vec3(1.0), mix(vec3(0.91, 0.94, 1.01), vec3(1.11, 1.07, 1.01), gap), sun);
		float mist = sun * (0.25 + 0.75 * gap) * (1.0 - SCREEN_UV.y);
		c += mist * (0.018 + shaft * 0.085) * vec3(1.0, 0.89, 0.54);
	}

	// Soft roll-off keeps detail in the white edges of clouds and water.
	c /= vec3(1.0) + max(c - vec3(0.72), vec3(0.0)) * 0.24;
	vec2 p = SCREEN_UV - 0.5;
	c *= 1.0 - vignette * smoothstep(0.12, 0.85, dot(p, p) * 2.0);
	COLOR = vec4(mix(source, clamp(c, 0.0, 1.0), strength), 1.0);
}
