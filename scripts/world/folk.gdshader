shader_type canvas_item;
// Clothes, hair and skin of somebody's own colours. `parts` says which part each dot
// of the picture belongs to (tools/people_zones.py). The same sum as dye() there.

uniform sampler2D parts : filter_nearest;
uniform vec4 colours[6]; // the new colour, and how light that part is on average (0: stays as it is)

void fragment() {
	int part = int(texture(parts, UV).r * 255.0 + 0.5) / 40;
	if (part > 0 && part < 6 && colours[part].a > 0.0) {
		float k = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11)) / colours[part].a;
		vec3 c = colours[part].rgb;
		COLOR.rgb = k < 1.0 ? c * k : c + (1.0 - c) * clamp((k - 1.0) * 0.35, 0.0, 1.0);
	}
}
