shader_type canvas_item;
// Cloth that hangs from its upper end and moves in the wind: still at the knot,
// the further down the wider it swings.
uniform float knot = 0.2;   // where it begins to hang, 0 to 1 down the picture
uniform float swing = 24.0; // how far the lowest end goes, in picture dots

varying vec4 tint; // COLOR holds the still picture already in fragment()

void vertex() {
	tint = COLOR;
}

void fragment() {
	float down = clamp((UV.y - knot) / (1.0 - knot), 0.0, 1.0);
	float y = UV.y / TEXTURE_PIXEL_SIZE.y;
	float x = UV.x / TEXTURE_PIXEL_SIZE.x;
	float gust = 0.65 + 0.35 * sin(TIME * 0.55);
	float off = sin(TIME * 2.1 - y * 0.016 + x * 0.006) * 0.72 + sin(TIME * 3.7 - y * 0.034 + x * 0.011) * 0.28;
	float move = (off * gust + 0.25 * gust) * swing * pow(down, 0.8);
	vec2 at = vec2(UV.x - round(move) * TEXTURE_PIXEL_SIZE.x, UV.y);
	COLOR = tint * ((at.x < 0.0 || at.x > 1.0) ? vec4(0.0) : texture(TEXTURE, at));
}
