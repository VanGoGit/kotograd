shader_type spatial;
render_mode world_vertex_coords, specular_disabled, diffuse_toon;
uniform float wind;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float bend = smoothstep(0.0, 4.65, VERTEX.y - base.y);
	// Even between gusts the ends of the fronds stir in the sea air.
	float sway = sin(TIME * 1.7 + base.x * 0.87 + base.z * 1.23);
	VERTEX.x += bend * (0.076 * sway + wind * (0.19 + 0.10 * sway));
	VERTEX.y += bend * (0.044 + 0.05 * abs(wind)) * sin(VERTEX.x * 2.2 + TIME * 3.2);
}

#include "res://scripts/harbor/gouache.gdshaderinc"

void fragment() {
	ALBEDO = painted(COLOR.rgb, UV, UV2) * .94;
	ROUGHNESS = .33;
}
