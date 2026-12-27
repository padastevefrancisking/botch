shader_type canvas_item;
// Two layers of mist that drift past each other, in a few flat shades so that it fits pixel art.

// Moved by the script, so it can stand still
uniform float time = 0.0;
uniform vec4 thin_color : source_color = vec4(0.078, 0.106, 0.106, 1.0);
uniform vec4 thick_color : source_color = vec4(0.204, 0.275, 0.263, 1.0);
uniform float cell_size = 2.0;
// How many pixels wide a bank of mist is
uniform float bank = 90.0;
uniform float shades = 5.0;
// In pixels per second
uniform float speed = 5.0;

varying vec2 place;

void vertex() {
	place = VERTEX;
}

float random(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(0.0, 1.0, fract(at));
	float top = mix(random(cell), random(cell + vec2(1.0, 0.0)), part.x);
	float bottom = mix(random(cell + vec2(0.0, 1.0)), random(cell + vec2(1.0, 1.0)), part.x);
	return mix(top, bottom, part.y);
}

void fragment() {
	// Wider than high, like mist over the ground
	vec2 at = floor(place / cell_size) * cell_size / bank * vec2(1.0, 2.2);
	float drift = time * speed / bank;
	float far = noise(at + vec2(drift, 0.0)) * 0.6 + noise(at * 2.3 + vec2(drift, 7.0)) * 0.4;
	float near = noise(at * 1.4 - vec2(drift * 1.7, 3.0));
	float amount = smoothstep(0.25, 0.85, far * 0.6 + near * 0.4);
	COLOR = mix(thin_color, thick_color, floor(amount * shades) / shades);
}
