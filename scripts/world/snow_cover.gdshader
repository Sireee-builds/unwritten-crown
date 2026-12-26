shader_type canvas_item;
// Snow on the ground: deep in patches, thin elsewhere, soft at the edge of the village.
uniform vec2 size = vec2(1000.0, 1000.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = floor(UV * size * 2.0) / 2.0;
	float n = noise(at / 52.0) * 0.5 + noise(at / 14.0) * 0.28 + noise(at / 3.5) * 0.14 + hash(at) * 0.08;
	float deep = step(0.36, n);
	float thin = step(0.29, n) * 0.55;
	vec2 rim = min(UV, 1.0 - UV) * size;
	float edge = step(0.35, clamp(min(rim.x, rim.y) / 90.0, 0.0, 1.0) * (0.5 + n));
	// four plain tones, lit from the upper left, like the rest of the ground
	float up = noise((at + vec2(-2.5, -2.5)) / 14.0) * 0.28 + noise((at + vec2(-2.5, -2.5)) / 3.5) * 0.14 - noise(at / 14.0) * 0.28 - noise(at / 3.5) * 0.14;
	float tone = clamp(0.62 + up * 3.4 + (hash(at) - 0.5) * 0.12, 0.0, 1.0);
	tone = floor(tone * 4.0 + 0.5) / 4.0;
	vec3 white = mix(vec3(0.55, 0.64, 0.78), vec3(0.84, 0.88, 0.94), tone);
	COLOR = vec4(white, max(deep * 0.93, thin) * edge);
}
