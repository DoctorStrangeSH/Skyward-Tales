shader_type canvas_item;

// The hanging tips respond to a shared wind. Roots stay on the cliff.
uniform float clock;
void vertex() {
	vec2 foot = MODEL_MATRIX[3].xy;
	float phase = dot(foot, vec2(0.025, 0.009));
	float wind = sin(clock * 1.8 + phase) + sin(clock * 0.63 + phase * 0.5);
	VERTEX.x += 3.4 * wind * UV.y;
}
