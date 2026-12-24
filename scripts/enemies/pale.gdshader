shader_type canvas_item;
// A creature gone white: its colours washed out, its shadows kept.
uniform float pale : hint_range(0.0, 1.0) = 0.8;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float light = pow(max(c.r, max(c.g, c.b)), 0.62);
	vec3 bone = light * vec3(1.0, 0.985, 0.94);
	COLOR = vec4(mix(c.rgb, bone, pale), c.a);  // the tint is applied after this
}
