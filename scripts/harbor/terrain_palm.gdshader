shader_type spatial;
render_mode world_vertex_coords, specular_disabled, diffuse_toon;
uniform float wind;
#include "res://scripts/harbor/roof_snow.gdshaderinc"

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	local_point = VERTEX - base;
	float bend = smoothstep(0.0, 4.65, VERTEX.y - base.y);
	// Even between gusts the ends of the fronds stir in the sea air.
	float sway = sin(TIME * 1.7 + base.x * 0.87 + base.z * 1.23);
	VERTEX.x += bend * (0.076 * sway + wind * (0.19 + 0.10 * sway));
	VERTEX.y += bend * (0.044 + 0.05 * abs(wind)) * sin(VERTEX.x * 2.2 + TIME * 3.2);
}

#include "res://scripts/harbor/gouache.gdshaderinc"

void fragment() {
	vec3 base = painted(COLOR.rgb, UV, UV2) * .94;
	ALBEDO = snow_cap(base,(INV_VIEW_MATRIX * vec4(NORMAL,0.)).y,.2);
	ROUGHNESS = .33;
}
