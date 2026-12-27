shader_type canvas_item;
// Takes the colour out, for whoever is away or can't be chosen.

// 0 keeps every colour, 1 is only grey
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float brightness : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	// Green looks brightest to the eye, and blue darkest
	float light = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	COLOR.rgb = mix(COLOR.rgb, vec3(light * brightness), strength);
}
