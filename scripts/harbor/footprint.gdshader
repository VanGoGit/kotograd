shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;

uniform float side;
uniform bool blocked;
uniform bool removal;
uniform bool fill_plot;
const vec3 INK = vec3(0.09, 0.24, 0.29);
const vec3 CREAM = vec3(1.0, 0.97, 0.87);
const vec3 MINT = vec3(0.28, 1.0, 0.74);
const vec3 CORAL = vec3(1.0, 0.34, 0.25);
const vec3 SUN = vec3(1.0, 0.78, 0.29);

void fragment() {
	// All widths in metres. Only the corner brackets extend outside the
	// plot, so the actual line always follows the footprint of the house.
	vec2 p = abs(UV - 0.5) * (side + 0.64);
	vec2 q = p - (side * 0.5 - 0.30);
	float edge = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - 0.30;
	float aa = clamp(fwidth(edge) * 0.55, 0.016, 0.14);
	float corner = smoothstep(-0.65, -0.56, min(q.x, q.y));
	float radius = 0.08 + 0.5 * aa + 0.075 * corner;
	float band = 1.0 - smoothstep(radius - aa, radius + aa, abs(edge));
	float outer = radius + 0.05;
	float outline = 1.0 - smoothstep(outer - aa, outer + aa, abs(edge));
	float cross_mark = max(abs(p.x - p.y) - 0.14, max(p.x, p.y) - 0.20 * side);
	float mark = blocked ? 1.0 - smoothstep(-aa, aa, cross_mark) : 0.0;
	vec3 tint = blocked ? CORAL : (removal ? SUN : MINT);
	vec3 border = mix(INK, mix(tint, CREAM, corner), band);
	ALBEDO = mix(mix(tint, CREAM, mark), border, outline);
	// The brackets stay readable even if an eave obscures the site.
	// Keep the preview in its own colours until there is an obstruction.
	float fill = (blocked || fill_plot) ? (0.32 + 0.05 * sin(TIME * 3.2)) : 0.0;
	ALPHA = mix(max(fill, mark), 1.0, outline) * (1.0 - smoothstep(outer, outer + aa, edge));
}
