shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float stroke_width = 0.;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1., 1.);
}

void fragment() {
	// Reverse-Z depth is affine across a flat surface. The second difference
	// skips sloping ground, paint and window mullions. Draw on the far side.
	float auto_width = clamp(floor(VIEWPORT_SIZE.y/610.+0.5), 1., 3.);
	vec2 pixel = vec2(stroke_width > 0. ? stroke_width : auto_width) / VIEWPORT_SIZE;
	float c = textureLod(depth_map, SCREEN_UV, 0.).r;
	float a = textureLod(depth_map, SCREEN_UV + vec2(pixel.x,0.), 0.).r;
	float b = textureLod(depth_map, SCREEN_UV - vec2(pixel.x,0.), 0.).r;
	float d = textureLod(depth_map, SCREEN_UV + vec2(0.,pixel.y), 0.).r;
	float e = textureLod(depth_map, SCREEN_UV - vec2(0.,pixel.y), 0.).r;
	float front = max(max(a,b), max(d,e));
	float edge = max(a+b,d+e) - 2.*c;
	vec4 v = INV_PROJECTION_MATRIX * vec4(0.,0.,mix(CLIP_SPACE_FAR,1.,front),1.);
	float dist = -v.z/v.w;
	float pen = smoothstep(.012,.036, edge / max(front, .00001)) * (1.-smoothstep(19.,82.,dist));
	if (pen < .025) { discard; }
	ALBEDO = vec3(.225,.172,.242);
	ALPHA = .86 * pen;
}
