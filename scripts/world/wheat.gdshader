shader_type canvas_item;
// Rows of ripe wheat. The wind runs over the field in waves, and the stalks bend
// aside where somebody walks. A row is one picture; each point of it is moved
// sideways the more the higher it stands above the ground.

uniform float rows = 7.0;
uniform vec2 sheet = vec2(292.0, 294.0);  // the whole picture in game pixels
uniform vec3 walkers[10];  // where they stand, and how wide they are
uniform int count = 0;  // how many there are; none in the rows that nobody is near

varying vec2 world;
varying float foot;
varying vec4 tint;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	foot = MODEL_MATRIX[3].y;
	tint = COLOR;
}

void fragment() {
	float tall = sheet.y / rows;
	float row = floor(UV.y * rows);
	float up = 1.0 - fract(UV.y * rows);  // 0 on the ground, 1 at the top of the picture
	float wave = sin(TIME * 1.5 - world.x * 0.021 - foot * 0.013);
	float gust = smoothstep(0.1, 1.0, sin(TIME * 0.43 - world.x * 0.0062 + foot * 0.0041) * 0.5 + 0.5);
	float lean = wave * (0.9 + 2.3 * gust) + sin(TIME * 3.7 + world.x * 0.11 + foot * 0.7) * 0.45 + gust * 1.8;
	float down = 0.0;
	for (int i = 0; i < count; i++) {
		vec2 off = vec2(world.x - walkers[i].x, (foot - walkers[i].y - 5.0) * 1.15) / walkers[i].z;
		float near = 1.0 - smoothstep(0.35, 1.0, length(off));
		lean += sign(off.x) * min(1.0, abs(off.x) * 3.0) * near * 7.0;
		down = max(down, near);
	}
	float seen = up / (1.0 - 0.5 * down);
	vec2 uv = vec2(UV.x - lean * up * up / sheet.x, (row + 1.0 - min(seen, 0.995)) / rows);
	vec4 c = texture(TEXTURE, uv);
	c.a *= step(seen, 0.995) * step(0.0, uv.x) * step(uv.x, 1.0);
	c.rgb *= 0.93 + (0.2 * gust + 0.06 * wave) * up;
	COLOR = tint * c;
}
