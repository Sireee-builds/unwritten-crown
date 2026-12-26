shader_type canvas_item;
render_mode blend_add, unshaded;
// A light that trembles a little, or (slow) breathes.
uniform float speed = 1.0;
uniform float depth = 0.3; // how much of it comes and goes

varying float strength;

void vertex() {
	vec2 at = MODEL_MATRIX[3].xy;
	float t = TIME * speed + at.x * 0.7 + at.y * 0.3;
	strength = 1.0 - depth * (0.5 + 0.28 * sin(t * 7.3) + 0.22 * sin(t * 12.1 + 1.7));
}

void fragment() {
	COLOR.a *= strength;
}
