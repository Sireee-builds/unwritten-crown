shader_type canvas_item;
// Leaves and stalks lean lightly in the wind: the foot stands still, the top moves.
// Each one is at another moment of the same gust, by where it stands.
uniform float lean = 5.0; // how far the top goes, in picture dots

void vertex() {
	vec2 at = MODEL_MATRIX[3].xy;
	float gust = 0.6 + 0.4 * sin(TIME * 0.5 + at.x * 0.004);
	VERTEX.x += (1.0 - UV.y) * lean * gust * (sin(TIME * 1.5 + at.x * 0.021 + at.y * 0.013) + 0.35 * sin(TIME * 3.3 + at.x * 0.05));
}
