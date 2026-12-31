shader_type spatial;
render_mode specular_disabled, diffuse_toon;

#include "res://scripts/harbor/gouache.gdshaderinc"
#include "res://scripts/harbor/roof_snow.gdshaderinc"

void vertex() {
	local_point = VERTEX;
}

void fragment() {
	vec3 base = painted(COLOR.rgb, UV, UV2) * .94;
	ALBEDO = snow_cap(base,(INV_VIEW_MATRIX * vec4(NORMAL,0.)).y,.4);
	ROUGHNESS = .36;
}
