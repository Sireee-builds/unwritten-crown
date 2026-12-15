shader_type canvas_item;
// Recolours the character layers' key colours into the chosen ramps.
// Skin keys are (k, 0, 255) and hair keys are (k, 255, 0), where
// k = 0, 64, 128, 192 or 255 picks entry 0-4 of the ramp
// (outline, dark, shadow, base, light). Other pixels pass through.

uniform vec4 skin_ramp[5] : source_color;
uniform vec4 hair_ramp[5] : source_color;

varying vec4 tint;

void vertex() {
	tint = COLOR; // vertex colour times modulate and self_modulate
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	int i = clamp(int(round(c.r * 4.0)), 0, 4);
	if (c.g < 0.02 && c.b > 0.98) {
		c.rgb = skin_ramp[i].rgb;
	} else if (c.g > 0.98 && c.b < 0.02) {
		c.rgb = hair_ramp[i].rgb;
	}
	COLOR = c * tint;
}
