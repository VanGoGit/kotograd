shader_type spatial;
render_mode specular_disabled, diffuse_toon;
#include "res://scripts/harbor/gouache.gdshaderinc"

varying vec2 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}

void fragment() {
	// Paint only pavement and tarmac, leaving the road markings and mosaics clean.
	vec3 tint = COLOR.rgb;
	if (COLOR.a < .75) {
		bool road = COLOR.a < .375;
		vec3 inks = print_inks(p / (road ? 4.0 : 2.4), vec2(road ? .875 : .625, .125));
		tint = pigments(tint, inks);
	}
	ALBEDO = tint * .94;
	ROUGHNESS = .36;
}
