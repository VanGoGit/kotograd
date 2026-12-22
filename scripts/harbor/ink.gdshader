shader_type spatial;
render_mode unshaded, cull_back;
uniform float night;

#include "res://scripts/harbor/gouache.gdshaderinc"

void fragment() {
	ALBEDO = painted(COLOR.rgb, UV, UV2) * mix(vec3(1.),vec3(.69,.73,.88),night);
}
