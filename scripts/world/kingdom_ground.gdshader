shader_type canvas_item;
// The kingdom's ground, drawn like Greenfield's (ground.gdshader) from a map of
// which texture lies where and how lit it is, here with one map pixel for every
// two game pixels. Many grounds are the same painting in other colours, so the
// colours are worked out here. On water the second
// number is not light but depth. Lava glows and moves.

uniform sampler2DArray layers : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray fine : filter_linear_mipmap, repeat_enable;  // paintings from 100 on: what one walks on
uniform sampler2DArray lava : filter_linear_mipmap, repeat_enable;
uniform sampler2D current : filter_linear, repeat_enable;
uniform int bed;         // what lies under shallow water
uniform vec4 tint[48];   // colour, and how much of its own colour stays
uniform vec4 base[48];   // the painting's middle colour, and its contrast
uniform vec2 kind[48];   // which painting, and how it lies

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

// Running water, `deep` game pixels from its bank: pebbles show through where it is
// shallow, streaks of the current run down it, and foam licks at the banks.
vec3 water(int layer, float deep, vec2 dx, vec2 dy) {
	vec3 own = base[layer].rgb * tint[layer].rgb;
	own = mix(vec3(dot(own, vec3(0.3, 0.59, 0.11))), own, 0.84);
	float pace = kind[layer].y < 3.5 ? 1.0 : 0.16;  // lakes hardly move
	vec4 slow = texture(current, world / 420.0 + vec2(TIME * 0.006, 0.0));
	vec2 bent = world + vec2((slow.b - 0.5) * 14.0, 0.0);
	float a, b;
	if (pace == 1.0) {
		a = texture(current, vec2(bent.x / 58.0, (bent.y - TIME * 40.0) / 104.0)).r;
		b = texture(current, vec2(bent.x / 83.0 + 0.37, (bent.y - TIME * 62.0) / 170.0)).g;
	} else {  // the wind draws low ripples across still water, two sets that pass through each other
		bent = world + vec2(0.0, (slow.b - 0.5) * 9.0);
		a = texture(current, vec2((bent.y - TIME * 2.2) / 66.0, (bent.x + TIME * 5.0) / 92.0)).r;
		b = texture(current, vec2((bent.y + TIME * 1.6) / 88.0 + 0.37, (bent.x - TIME * 3.6) / 118.0)).g;
	}
	float broad = texture(current, vec2(world.x / 170.0 + 0.6, (world.y - TIME * 26.0 * pace) / 260.0)).b;
	float calm = kind[layer].y < 3.5 ? 1.0 : 0.8;
	float wave = (a * 0.5 + b * 0.5 - 0.5) * calm + 0.5;
	vec3 c = own * (0.72 + 0.34 * broad + 0.55 * smoothstep(0.25, 0.8, wave)) * (1.4 - 0.5 * smoothstep(4.0, 40.0, deep));
	c += vec3(0.11, 0.18, 0.17) * smoothstep(0.71, 0.77, wave) * (0.35 + 0.65 * broad) * (pace == 1.0 ? 1.0 : 0.6);  // the light on the crests
	c += vec3(0.20, 0.26, 0.24) * smoothstep(0.84, 0.88, wave) * smoothstep(0.35, 0.7, broad);
	vec3 stones = textureGrad(layers, vec3((world + vec2(slow.b, a) * 2.5) / 168.0, kind[bed].x), dx * 1.5, dy * 1.5).rgb;
	stones = stones * mix(vec3(1.0), own * 2.6, 0.72) * 0.95;
	c = mix(stones, c, smoothstep(-2.0, 17.0, deep + (wave - 0.5) * 9.0));
	// two lines of foam that breathe in and out
	float swell = sin(TIME * 1.1 + slow.b * 9.0 + world.y * 0.03);
	float torn = texture(current, vec2(world.x / 64.0, (world.y - TIME * 16.0 * pace) / 120.0)).b;
	float line = 1.0 - smoothstep(0.55, 1.25, abs(deep - 2.6 - swell * 1.1 - (a - 0.5) * 2.2));
	float outer = 1.0 - smoothstep(0.3, 0.9, abs(deep - 7.5 - swell * 1.8 - (b - 0.5) * 5.0));
	vec3 froth = mix(own * 3.0 + 0.1, vec3(0.72, 0.84, 0.80), step(0.18, own.b));
	c = mix(c, froth, line * smoothstep(0.25, 0.5, torn) * 0.8 * (0.5 + 0.5 * calm));
	return mix(c, froth, outer * smoothstep(0.55, 0.8, torn) * 0.4 * calm);
}

vec3 painting(float picture, vec2 uv, vec2 dx, vec2 dy) {
	if (picture > 99.0) {
		return textureGrad(fine, vec3(uv, picture - 100.0), dx, dy).rgb;
	}
	return textureGrad(layers, vec3(uv, picture), dx, dy).rgb;
}

vec3 ground(int layer, bool second, float deep, vec2 dx, vec2 dy) {
	int way = int(kind[layer].y + 0.5);
	float picture = kind[layer].x;
	vec3 c;
	if (way == 3 || way == 4) {
		return water(layer, deep, dx, dy);
	}
	if (way == 6) {
		return tint[layer].rgb;
	}
	if (way == 5) {
		float t = TIME * 9.0;
		vec2 uv = world / 200.0;
		vec3 one = textureGrad(lava, vec3(uv, mod(floor(t), 16.0)), dx * 1.28, dy * 1.28).rgb;
		vec3 two = textureGrad(lava, vec3(uv, mod(floor(t) + 1.0, 16.0)), dx * 1.28, dy * 1.28).rgb;
		c = mix(one, two, fract(t));
		return c * (0.9 + 0.22 * sin(TIME * 1.3 + noise(world / 90.0) * 14.0));
	}
	if (way == 1 || way == 2) {
		c = painting(picture, (world + (second ? vec2(147.0, 101.0) : vec2(0.0))) / 256.0, dx, dy);
		if (picture == 100.0) {  // the streets: worn paler here, darker there
			c *= 0.86 + 0.26 * noise(world / 88.0);
		}
	} else {
		float finer = 256.0 / 168.0;
		vec2 uv = world / 168.0;
		float pick = noise(world / 74.0) * 8.0;
		float i = floor(pick);
		vec2 a = vec2(hash(vec2(i, 3.0)), hash(vec2(i, 7.0)));
		vec2 b = vec2(hash(vec2(i + 1.0, 3.0)), hash(vec2(i + 1.0, 7.0)));
		c = mix(painting(picture, uv + a, dx * finer, dy * finer), painting(picture, uv + b, dx * finer, dy * finer), smoothstep(0.35, 0.65, fract(pick)));
	}
	c = base[layer].rgb + (c - base[layer].rgb) * base[layer].a;
	float grey = dot(c, vec3(0.3, 0.59, 0.11));
	return max(vec3(0.0), (vec3(grey) + (c - vec3(grey)) * tint[layer].a) * tint[layer].rgb);
}

void fragment() {
	ivec2 size = textureSize(TEXTURE, 0);
	vec2 p = UV * vec2(size) - 0.5;
	ivec2 from = ivec2(floor(p));
	vec2 f = fract(p);
	float weights[4] = {(1.0 - f.x) * (1.0 - f.y), f.x * (1.0 - f.y), (1.0 - f.x) * f.y, f.x * f.y};
	vec2 dx = dFdx(world / 256.0) * 0.72;
	vec2 dy = dFdy(world / 256.0) * 0.72;
	int what[4];
	float light = 0.0;
	float deep = 0.0;
	for (int i = 0; i < 4; i++) {
		vec4 map = texelFetch(TEXTURE, clamp(from + ivec2(i % 2, i / 2), ivec2(0), size - 1), 0);
		what[i] = int(map.r * 255.0 + 0.5);
		float way = kind[what[i] % 128].y;
		if (way > 2.5 && way < 4.5) {  // for water it is the depth
			deep += map.a * 127.5 * weights[i];
			light += 0.5 * weights[i];
		} else {
			light += map.a * weights[i];
		}
	}
	vec3 color;
	if (what[0] == what[1] && what[0] == what[2] && what[0] == what[3]) {
		color = ground(what[0] % 128, what[0] >= 128, deep, dx, dy);  // nearly everywhere
	} else {
		color = vec3(0.0);
		float total = 0.0;
		for (int i = 0; i < 4; i++) {
			float w = weights[i] * weights[i];
			color += ground(what[i] % 128, what[i] >= 128, deep, dx, dy) * w;
			total += w;
		}
		color /= total;
	}
	COLOR = vec4(color * light * (255.0 / 128.0), 1.0);
}
