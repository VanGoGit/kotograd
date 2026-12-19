shader_type spatial;
render_mode world_vertex_coords, specular_disabled, diffuse_toon;
uniform float wind;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float bend = smoothstep(0.0, 4.65, VERTEX.y - base.y);
	float gust = 0.6 + 0.3 * sin(TIME * 1.7 + base.x * 0.87 + base.z * 1.23);
	VERTEX.x += wind * bend * (0.32 * gust + 0.04 * sin(TIME * 2.4 + VERTEX.z));
	VERTEX.y += abs(wind) * bend * 0.05 * sin(VERTEX.x * 2.2 + TIME * 3.2);
}

void fragment() {
	ALBEDO = COLOR.rgb * .94;
	ROUGHNESS = .33;
}
