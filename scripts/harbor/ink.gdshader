shader_type spatial;
render_mode unshaded, cull_back;
uniform float night;

void fragment() {
	// Flat colours. The same camera pass outlines characters and props.
	ALBEDO = COLOR.rgb * mix(vec3(1.),vec3(.69,.73,.88),night);
}
