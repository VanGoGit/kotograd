shader_type spatial;
render_mode specular_disabled, diffuse_toon;

void fragment() {
	ALBEDO = COLOR.rgb * .94;
	ROUGHNESS = .36;
}
