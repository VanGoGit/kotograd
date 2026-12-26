shader_type spatial;
render_mode unshaded;

// The car supplies the current colour. The Blender strip catches white
// even on a blue beacon or a red brake light.
void fragment() {
	float glint = 1. - step(.45, abs(COLOR.a*255.-5.));
	ALBEDO = mix(COLOR.rgb, vec3(1.,.992,.935), glint*.76);
}
