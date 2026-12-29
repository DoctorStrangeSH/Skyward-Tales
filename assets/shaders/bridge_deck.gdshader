shader_type canvas_item;

// The southern apron is a flattened painting. Reuse its warm wooden deck
// above the hanging cliff, leaving cool sky visible between the ropes.
void fragment() {
	vec3 art = texture(TEXTURE, UV).rgb;
	COLOR.a *= smoothstep(0.055, 0.14, art.r - art.b);
}
