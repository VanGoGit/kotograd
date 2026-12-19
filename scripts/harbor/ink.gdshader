shader_type spatial;
render_mode unshaded, cull_back;
uniform float night;

void fragment() {
	// Solid swatches and a dark reverse hull exported from Blender.
	// Keep the smile legible in shadow, including on mobile.
	ALBEDO = COLOR.rgb * mix(vec3(1.),vec3(.69,.73,.88),night);
}
