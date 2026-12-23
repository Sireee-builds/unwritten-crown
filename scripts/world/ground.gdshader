shader_type canvas_item;
// The ground is drawn live from the seamless textures. The sprite's own
// texture is a map with one pixel per game pixel: red says which texture,
// green picks a shifted copy (hides the repeat), blue is light and shadow.

uniform sampler2DArray layers : filter_linear_mipmap, repeat_enable;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec3 map = texture(TEXTURE, UV).rgb;
	int layer = int(map.r * 255.0 + 0.5);
	vec2 at = world;
	if (map.g > 0.5 && layer != 9) {  // furrows must stay in line
		at += vec2(147.0, 101.0);
	}
	vec3 color = vec3(0.52, 0.61, 0.59);  // foam along the water's edge
	if (layer < 14) {
		color = textureGrad(layers, vec3(at / 256.0, float(layer)), dFdx(world / 256.0), dFdy(world / 256.0)).rgb;
	}
	COLOR = vec4(color * map.b * (255.0 / 128.0), 1.0);
}
