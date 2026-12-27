shader_type canvas_item;
// Burns away in clumps of pixels, with a glowing edge. 0 is whole, 1 is gone.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 edge_color : source_color = vec4(1.0, 0.68, 0.36, 1.0);
uniform float edge_width : hint_range(0.0, 0.5) = 0.12;
// How big each square is, and how many squares make a clump
uniform float cell_size = 2.0;
uniform float clump = 7.0;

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
	vec2 cell = floor(place / cell_size);
	float amount = noise(cell / clump) * 0.8 + random(cell) * 0.2;
	// Goes a bit further than the noise, so 0 and 1 are really whole and gone
	float burned = progress * (1.0 + edge_width);
	if (amount < burned - edge_width || progress >= 1.0) {
		COLOR.a = 0.0;
	} else if (amount < burned) {
		COLOR.rgb = edge_color.rgb;
	}
}
