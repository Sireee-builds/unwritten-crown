shader_type canvas_item;
// A banner painted on a wall: folds run down the cloth, its edges stay where they are.
uniform vec4 part; // of the painting: left, top, width, height (0 to 1)

varying vec4 tint; // COLOR holds the still picture already in fragment()

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 in_it = (UV - part.xy) / part.zw;
	float loose = sin(clamp(in_it.x, 0.0, 1.0) * PI) * smoothstep(0.08, 0.5, in_it.y) * smoothstep(1.0, 0.85, in_it.y);
	float fold = sin(TIME * 1.7 - in_it.y * 7.0 + in_it.x * 3.0 + part.x * 40.0);
	vec4 c = texture(TEXTURE, UV + vec2(fold * loose * 5.0 * TEXTURE_PIXEL_SIZE.x, 0.0));
	c.rgb *= 1.0 + 0.13 * loose * cos(TIME * 1.7 - in_it.y * 7.0 + in_it.x * 3.0 + part.x * 40.0);
	COLOR = tint * c;
}
