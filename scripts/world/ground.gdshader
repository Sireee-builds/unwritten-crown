shader_type canvas_item;
// The ground is drawn live from the seamless textures. The sprite's own
// texture is a map with one pixel per game pixel, kept in two channels to save
// a phone's memory: grey says which texture, plus 128 for a shifted copy (hides
// the repeat), and alpha is light and shadow.

uniform sampler2DArray layers : filter_linear_mipmap, repeat_enable;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Laid stones, furrows and wheat keep their pattern; everything that grows or
// lies loose is drawn finer, from copies that slide past each other so that no
// repeat can be seen.
vec3 ground(int layer, bool second, vec2 dx, vec2 dy) {
	if (layer >= 14) {
		return vec3(0.52, 0.61, 0.59);  // foam along the water's edge
	}
	if (layer == 4 || layer == 8 || layer == 9 || layer == 10) {
		vec2 at = world + ((second && layer != 9) ? vec2(147.0, 101.0) : vec2(0.0));
		return textureGrad(layers, vec3(at / 256.0, float(layer)), dx, dy).rgb;
	}
	float finer = 256.0 / 168.0;
	vec2 uv = world / 168.0;
	float pick = noise(world / 74.0) * 8.0;
	float i = floor(pick);
	vec2 a = vec2(hash(vec2(i, 3.0)), hash(vec2(i, 7.0)));
	vec2 b = vec2(hash(vec2(i + 1.0, 3.0)), hash(vec2(i + 1.0, 7.0)));
	vec3 one = textureGrad(layers, vec3(uv + a, float(layer)), dx * finer, dy * finer).rgb;
	vec3 two = textureGrad(layers, vec3(uv + b, float(layer)), dx * finer, dy * finer).rgb;
	return mix(one, two, smoothstep(0.35, 0.65, fract(pick)));
}

void fragment() {
	// Blend the four nearest map pixels, so edges between textures and between
	// light and shade are smooth curves and not one-pixel stairs.
	ivec2 size = textureSize(TEXTURE, 0);
	vec2 p = UV * vec2(size) - 0.5;
	ivec2 base = ivec2(floor(p));
	vec2 f = fract(p);
	float weights[4] = {(1.0 - f.x) * (1.0 - f.y), f.x * (1.0 - f.y), (1.0 - f.x) * f.y, f.x * f.y};
	// a little under 1: favour the sharper mipmap
	vec2 dx = dFdx(world / 256.0) * 0.72;
	vec2 dy = dFdy(world / 256.0) * 0.72;
	vec3 color = vec3(0.0);
	float light = 0.0;
	float total = 0.0;
	for (int i = 0; i < 4; i++) {
		ivec2 cell = clamp(base + ivec2(i % 2, i / 2), ivec2(0), size - 1);
		vec4 map = texelFetch(TEXTURE, cell, 0);
		int kind = int(map.r * 255.0 + 0.5);
		int layer = kind % 128;
		// raising the weights narrows the blend: soft, not blurry
		float w = weights[i] * weights[i] * weights[i];
		color += ground(layer, kind >= 128, dx, dy) * w;
		total += w;
		light += map.a * weights[i];
	}
	COLOR = vec4(color / total * light * (255.0 / 128.0), 1.0);
}
