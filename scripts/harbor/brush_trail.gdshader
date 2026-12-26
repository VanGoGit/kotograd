shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

// Each accepted tile knows its connected neighbours. A rejected plot
// breaks the ribbon rather than drawing a street through a building.
uniform bool removal;

void fragment() {
	vec2 p = UV - 0.5;
	float x = p.x < 0.0 ? COLOR.r : COLOR.g;
	float y = p.y < 0.0 ? COLOR.b : COLOR.a;
	float across = max(abs(p.x) - 0.5 * x, abs(p.y));
	float along = max(abs(p.y) - 0.5 * y, abs(p.x));
	float d = min(min(across, along) - 0.068, length(p) - 0.132);
	float aa = clamp(fwidth(d) * 0.6, 0.005, 0.055);
	vec3 ink = vec3(0.09, 0.24, 0.29);
	vec3 tint = removal ? vec3(1.0, 0.78, 0.29) : vec3(0.28, 1.0, 0.74);
	vec3 ribbon = mix(tint, vec3(1.0, 0.97, 0.87), 1.0 - smoothstep(0.045, 0.075, length(p)));
	ALBEDO = mix(ribbon, ink, smoothstep(-aa, aa, d));
	ALPHA = 1.0 - smoothstep(0.035 - aa, 0.035 + aa, d);
}
