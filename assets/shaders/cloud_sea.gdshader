shader_type canvas_item;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 point = (world + vec2(267.0, -312.0)) / 665.0;
	vec2 mirrored = vec2(1.0) - abs(mod(point, 2.0) - vec2(1.0));
	COLOR = texture(TEXTURE, mirrored);
}
