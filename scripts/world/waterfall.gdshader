shader_type canvas_item;
// Water falling down a rock face. It curls over the edge, falls faster and faster in
// long torn strands, breaks into spray at the foot, and the rings run out over the pool.

uniform sampler2D current : filter_linear, repeat_enable;  // streaks (red, green) and swirls (blue)
uniform float half_wide = 34.0;
uniform vec2 size = vec2(136.0, 246.0);  // of the whole picture, in game pixels
uniform float drop = 184.0;              // from the edge down to the pool
uniform vec3 dark : source_color = vec3(0.07, 0.25, 0.30);
uniform vec3 mid : source_color = vec3(0.20, 0.50, 0.56);
uniform vec3 pale : source_color = vec3(0.54, 0.77, 0.80);
uniform vec3 white : source_color = vec3(0.84, 0.94, 0.95);

// How long the water has been falling at this height: strands stretch as they speed up.
float falling(float y) {
	return sqrt(max(y, 0.0) + 14.0);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 at = vec2((UV.x - 0.5) * size.x, UV.y * size.y - 6.0);
	float down = clamp(at.y / drop, 0.0, 1.0);
	float t = falling(at.y);
	float x = at.x / (1.0 + 0.10 * down);  // it spreads a little on its way
	float sway = (texture(current, vec2(x / 190.0, (t - TIME * 6.0) * 0.03)).b - 0.5) * 5.0 * down;
	x += sway;

	// three sheets of water, one behind the other, each at its own speed
	float back = texture(current, vec2(x / 118.0 + 0.13, (t - TIME * 7.0) * 0.105)).g;
	float body = texture(current, vec2(x / 92.0 + 0.41, (t - TIME * 8.6) * 0.120)).r;
	float front = texture(current, vec2(x / 74.0 + 0.77, (t - TIME * 10.4) * 0.095)).r;
	float gust = texture(current, vec2(x / 210.0, (t - TIME * 8.0) * 0.075)).b;  // thick and thin places come down too

	vec3 c = mix(dark, mid, smoothstep(0.25, 0.60, back) * 0.65 + 0.35 * smoothstep(0.3, 0.7, gust));
	c = mix(c, pale * 0.86, smoothstep(0.60, 0.70, body * 0.72 + gust * 0.28) * 0.85);
	c = mix(c, dark, smoothstep(0.80, 0.90, back) * 0.45);  // the rock shows dark between the strands
	c = mix(c, white, smoothstep(0.75, 0.82, front * 0.68 + gust * 0.32 + down * 0.05));
	c *= 0.78 + 0.22 * smoothstep(0.0, 0.5, 1.0 - abs(x) / half_wide) + 0.10 * down;
	// the edge it curls over: smooth and dark first, then it catches the light
	float curl = at.y - 4.0 * (1.0 - pow(abs(x) / half_wide, 2.0)) + (gust - 0.5) * 6.0;
	c = mix(mix(dark, mid, 0.55 + 0.3 * back), c, smoothstep(1.0, 7.0, curl));
	c = mix(c, mix(pale, white, body), smoothstep(3.0, 6.0, curl) * (1.0 - smoothstep(7.0, 15.0 + body * 8.0, curl)) * 0.6);

	// torn at both sides, with single strands that let go of the rest
	float side = half_wide - abs(x);
	float torn = side + (body - 0.66) * 11.0 * (0.25 + down) + (gust - 0.5) * 6.0;
	float a = smoothstep(-0.6, 1.2, torn);
	a = max(a, smoothstep(0.84, 0.90, front) * smoothstep(-6.0, -4.0, side) * smoothstep(0.1, 0.5, down) * 0.7);
	a *= smoothstep(-2.0, 5.0, curl + (back - 0.5) * 6.0);
	a *= 1.0 - smoothstep(drop - 5.0, drop + 5.0, at.y + (body - 0.5) * 10.0);

	// where it strikes: puffs of foam that swell, rise, drift outward and burst
	vec2 foot = vec2(at.x, at.y - drop);
	float grain = texture(current, vec2(foot.x / 34.0, foot.y / 34.0 + TIME * 0.35)).b;
	float grain2 = texture(current, vec2(foot.x / 78.0 + 0.4, foot.y / 60.0 + TIME * 0.30)).b;
	float highest = 0.0;
	float shine = 0.0;
	for (int i = 0; i < 26; i++) {
		float n = float(i);
		float clock = TIME * (0.75 + 0.5 * hash(vec2(n, 7.0))) + hash(vec2(n, 8.0));
		float turn = floor(clock);
		float age = fract(clock);
		float place = (n + hash(vec2(n, turn + 0.5))) / 26.0 * 2.0 - 1.0;  // spread evenly from side to side
		float r = (4.0 + 5.5 * hash(vec2(turn, n + 9.0))) * pow(age, 0.35) * (1.0 - age * age) * 1.45;
		vec2 middle = vec2(place * (half_wide + 3.0 + 13.0 * age), 5.0 - (6.0 + 15.0 * hash(vec2(n + 4.0, turn))) * age * (1.2 - 0.6 * abs(place)));
		vec2 off = (foot - middle) / vec2(r * 1.15 + 0.01, r + 0.01);
		float d = length(off) + (grain - 0.5) * 0.55;
		float high = r * sqrt(max(1.0 - d * d, 0.0));
		if (d < 1.0 && high > highest) {
			highest = high;
			shine = 0.62 - 0.42 * off.y - 0.22 * off.x + (grain - 0.5) * 0.3;
		}
	}
	float churn = grain * 0.5 + grain2 * 0.5;
	float bed = 1.0 - length(vec2(foot.x / (half_wide + 9.0), (foot.y - 3.0) / 9.0));  // the churning water under them
	float foam = max(smoothstep(0.2, 1.0, highest), smoothstep(0.0, 0.1, bed + (churn - 0.6) * 0.9));
	vec3 froth = mix(mid * 1.25, pale, smoothstep(0.40, 0.50, churn));
	froth = highest > 0.2 ? mix(mix(mid, pale, 0.62), mix(pale, white, 0.35), smoothstep(0.30, 0.42, shine)) : froth;
	froth = mix(froth, white, highest > 0.2 ? smoothstep(0.58, 0.70, shine) : smoothstep(0.60, 0.68, churn));
	// and the fine mist that hangs over it
	float mist = 1.0 - length(vec2(foot.x / (half_wide + 30.0), (foot.y + 12.0) / 44.0));
	mist = smoothstep(0.0, 0.9, mist + (grain2 - 0.5) * 0.6) * 0.42;

	// rings and shreds of foam that the river carries off
	float far = length(vec2(foot.x / 1.25, foot.y * 1.7));
	float ring = texture(current, vec2(foot.x / 120.0, 0.3)).b;
	float wave = sin(far * 0.62 - TIME * 5.2 + ring * 5.0);
	float carried = texture(current, vec2(foot.x / 70.0, (foot.y - TIME * 34.0) / 110.0)).b;
	float pool = smoothstep(0.35, 0.85, wave) * smoothstep(0.42, 0.66, carried);
	pool *= step(0.0, foot.y) * (1.0 - smoothstep(16.0, 50.0, foot.y)) * (1.0 - smoothstep(half_wide - 8.0, half_wide - 1.0, abs(foot.x)));

	// drops thrown up from the foot, each on its own arc
	float drops = 0.0;
	for (int i = 0; i < 12; i++) {
		float n = float(i);
		float clock = TIME * (0.95 + 0.4 * hash(vec2(n, 1.0))) + hash(vec2(n, 2.0));
		float turn = floor(clock);
		float age = fract(clock);
		float from = (hash(vec2(n, turn)) - 0.5) * 2.0 * half_wide;
		float leap = 16.0 + 24.0 * hash(vec2(turn, n + 5.0));
		vec2 where = vec2(from + sign(from) * age * (8.0 + 14.0 * hash(vec2(n + 3.0, turn))), -leap * 4.0 * age * (1.0 - age) - 4.0);
		drops = max(drops, (1.0 - smoothstep(0.7, 1.4, length(foot - where))) * (1.0 - age * 0.6));
	}

	// one over the other
	vec3 color = c;
	float alpha = a;
	float over = pool * 0.6 * (1.0 - alpha);
	color = mix(color, pale, over / max(alpha + over, 0.001));
	alpha += over;
	over = mist;
	color = mix(color, white, over / max(over + alpha * (1.0 - over), 0.001));
	alpha = over + alpha * (1.0 - over);
	over = max(foam * 0.94, drops);
	color = mix(color, mix(froth, white, drops), over / max(over + alpha * (1.0 - over), 0.001));
	alpha = over + alpha * (1.0 - over);
	COLOR = vec4(color, alpha);
}
