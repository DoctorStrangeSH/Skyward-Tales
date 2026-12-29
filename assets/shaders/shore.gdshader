shader_type canvas_item;

// Feather a narrow strip where the overhanging cliff meets the meadow.
// The outcrop's own pixels form the transition, at the same scale as its art.
uniform vec2 map_size;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float x = min(world.x, map_size.x - world.x);
	float edge = min(x, world.y);
	float w = edge + sin(world.y * 0.124 + world.x * 0.08) * 2.6;
	COLOR.a *= 1.0 - smoothstep(-3.0, 16.0, w);
	COLOR.rgb *= mix(vec3(0.97, 0.97, 1.0), vec3(0.71, 0.85, 0.92), smoothstep(-19.0, 7.0, w));
}
