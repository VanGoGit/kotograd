// The grid lives in the ground and water materials. It follows the very
// same triangles as the ray cast, with no second mesh above the island.
uniform bool show_plots = false;

vec3 plots(vec3 base, vec2 tile, float amount) {
	if (!show_plots) {
		return base;
	}
	// Work in screen pixels. Leave only five-tile divisions when zoomed
	// out, then let even those fade before they can turn into moiré.
	vec2 pixel = max(fwidth(tile), vec2(0.0001));
	float scale = max(pixel.x, pixel.y);
	vec2 edge = abs(fract(tile + 0.5) - 0.5) / pixel;
	vec2 block = abs(fract(tile * 0.2 + 0.5) - 0.5) * 5.0 / pixel;
	float near_grid = 1.0 - smoothstep(0.035, 0.11, scale);
	float far_grid = 1.0 - smoothstep(0.14, 0.37, scale);
	float thin = (1.0 - smoothstep(0.12, 1.12, min(edge.x, edge.y))) * near_grid;
	float thick = (1.0 - smoothstep(0.32, 1.32, min(block.x, block.y))) * far_grid;
	float pins = (1.0 - smoothstep(1.0, 2.0, length(edge))) * near_grid;
	vec3 ink = mix(base, vec3(0.09, 0.24, 0.29), amount * max(thin * 0.37, thick * 0.47));
	return mix(ink, vec3(1.0, 0.97, 0.84), amount * pins * 0.93);
}
