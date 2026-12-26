shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float front;

void fragment() {
	// Рисуем только те участки силуэта, перед которыми есть преграда.
	// Ближнюю границу самого кота исключаем, чтобы хвост не просвечивал.
	float depth = textureLod(depth_map, SCREEN_UV, 0.).r;
	vec4 point = INV_PROJECTION_MATRIX * vec4(0., 0., mix(CLIP_SPACE_FAR, 1., depth), 1.);
	if (-point.z / point.w > front) { discard; }
	// Разметка мордочки из cats.py. За преградой оставляем уши и усы,
	// иначе глаза и улыбка проступают даже со стороны затылка.
	int part = int(round(COLOR.a * 255.));
	if (part < 128 || (part >= 130 && part <= 133)) { discard; }
	float rim = 1. - abs(dot(NORMAL, VIEW));
	ALBEDO = mix(vec3(.91,.34,.075), vec3(1.,.97,.78), smoothstep(.08,.72,rim));
	ALPHA = .75 + .23 * rim;
}
