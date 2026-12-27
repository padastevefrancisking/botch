shader_type canvas_item;
// Covers everything in squares that disappear from left to right. 0 covers all, 1 is gone.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float cell_size = 16.0;
uniform float width = 640.0;
// How ragged the edge is
uniform float spread : hint_range(0.0, 1.0) = 0.35;

varying vec2 place;

void vertex() {
	place = VERTEX;
}

float random(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec2 cell = floor(place / cell_size);
	float turn = mix(cell.x * cell_size / width, random(cell), spread);
	if (turn < progress || progress >= 1.0) {
		COLOR.a = 0.0;
	}
}
