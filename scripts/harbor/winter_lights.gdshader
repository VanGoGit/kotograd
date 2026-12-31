shader_type spatial;
render_mode specular_disabled, diffuse_toon;

uniform float night;
varying float glow;

void vertex() {
	float id = round(COLOR.a * 255.);
	float phase = dot(MODEL_MATRIX[3].xz, vec2(.37, .82)) + id * 1.57;
	float pulse = .5 + .5 * sin(TIME * 2.3 + phase);
	glow = id == 64. ? (.84 + .16 * pulse) : (id < 64. ? (.47 + .53 * pulse) : 0.);
}

void fragment() {
	ALBEDO = COLOR.rgb * .92;
	ROUGHNESS = 1.;
	float glint = smoothstep(.80,.98, dot(NORMAL,vec3(-.42,.51,.75)));
	EMISSION = glow * (mix(.32,.75,night) * COLOR.rgb + vec3(.12,.102,.069) + .36 * glint);
}
