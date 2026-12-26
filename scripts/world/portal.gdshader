shader_type canvas_item;
// The light in a travel portal: it turns slowly inwards, in squares as large as
// the painted ones around it. The texture says where it is seen.

uniform vec3 light = vec3(0.4, 0.7, 0.5);
uniform float power = 0.0;  // 0 asleep, 0.26 awake, 1 with the hero in front of it, 2 when it opens
uniform vec2 middle = vec2(0.506, 0.53);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = (floor(UV * 112.0) + 0.5) / 112.0;
	vec2 off = (at - middle) / vec2(0.165, 0.335);
	float r = length(off);
	float turn = atan(off.y, off.x);
	float arms = 0.5 + 0.5 * sin(turn * 2.0 + r * 5.5 + TIME * 1.1 + noise(off * 2.2 + TIME * 0.15) * 3.0);
	float mist = noise(off * 3.0 - vec2(0.0, TIME * 0.35));
	float v = 0.20 + 0.38 * arms * (1.0 - r * 0.45) + 0.22 * mist + 0.45 * exp(-r * r * 5.0);
	v = floor(v * 9.0) / 9.0;
	float on = clamp(power * 2.6, 0.0, 1.0);
	vec3 c = light * v * (0.55 + 0.55 * power) + vec3(max(0.0, v - 0.75)) * 0.5 * power + vec3(max(0.0, power - 1.0)) * 0.7;
	COLOR = vec4(c, texture(TEXTURE, UV).a * on * COLOR.a);
}
