shader_type canvas_item;
render_mode blend_add, unshaded;
// Laid over a picture of the same shape. 0: a ray of light runs over crystal.
// 1: glowing cracks swell and fade. 2: carved lines light up one after the other.
uniform int kind = 0;
uniform vec4 light : source_color = vec4(1.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float shine = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	float much = 0.0;
	if (kind == 0) {
		float at = fract(TIME * 0.22) * 3.2 - 0.6;
		much = smoothstep(0.16, 0.0, abs(UV.x + UV.y * 0.6 - at)) * shine * 0.75;
		much += (0.5 + 0.5 * sin(TIME * 1.3 + UV.x * 9.0)) * smoothstep(0.75, 1.0, shine) * 0.3;
	} else if (kind == 1) {
		much = smoothstep(0.25, 0.6, c.r - c.b) * (0.5 + 0.5 * sin(TIME * 2.0 - UV.y * 9.0)) * 0.6;
	} else {
		float line = smoothstep(0.55, 0.3, shine) * smoothstep(0.08, 0.2, shine);
		float round = atan(UV.y - 0.5, UV.x - 0.5);
		much = line * (0.3 + 0.7 * pow(0.5 + 0.5 * sin(TIME * 0.9 - round), 2.0));
	}
	COLOR = vec4(light.rgb, light.a * much * c.a);
}
