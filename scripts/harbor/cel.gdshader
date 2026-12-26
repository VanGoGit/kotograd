shader_type spatial;
render_mode specular_disabled, diffuse_toon;

#include "res://scripts/harbor/gouache.gdshaderinc"

void fragment() {
	ALBEDO = painted(COLOR.rgb, UV, UV2) * .94;
	ROUGHNESS = .36;
}
