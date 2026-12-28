shader_type canvas_item;
// Draws a line of one pixel around the picture, for whoever is chosen or pointed at.

uniform vec4 line_color : source_color = vec4(1.0, 0.737, 0.459, 1.0);
// The middle of the picture where it is drawn. Use 0, 0 for a centred Sprite2D
uniform vec2 middle = vec2(8.0, 8.0);

void vertex() {
	// One pixel larger on every side, as many pictures reach their edge
	vec2 side = sign(VERTEX - middle);
	VERTEX += side;
	UV += side * TEXTURE_PIXEL_SIZE;
}

// 1 inside our own frame. Without it, the next picture in the sheet would show too
float inside(vec2 at, vec4 frame) {
	vec2 is_in = step(frame.xy, at) * step(at, frame.xy + frame.zw);
	return is_in.x * is_in.y;
}

void fragment() {
	float near = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 side = vec2[4](vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0))[i];
		vec2 at = UV + side * TEXTURE_PIXEL_SIZE;
		near = max(near, texture(TEXTURE, at).a * inside(at, REGION_RECT));
	}
	float own = texture(TEXTURE, UV).a * inside(UV, REGION_RECT);
	if (own < 0.5) {
		COLOR = vec4(line_color.rgb, line_color.a * step(0.5, near));
	}
}
