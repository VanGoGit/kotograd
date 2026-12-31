shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;

uniform float night;
varying vec2 corner;
varying float strength;
varying float star;

void vertex() {
	// All six vertices start at the bulb. UV stores offsets in metres, so
	// the halo faces the camera even on a sloping roof or a turned plot.
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX,1.)).xyz;
	float id = round(COLOR.a * 255.);
	float phase = dot(MODEL_MATRIX[3].xz, vec2(.37, .82)) + id * 1.57;
	float pulse = .5 + .5 * sin(TIME * 2.3 + phase);
	star = step(63.,id);
	float dusk = smoothstep(.04,.92,night) * (1.-smoothstep(27.,58.,-VERTEX.z));
	strength = dusk * mix(.43 + .57 * pulse, .86 + .14 * pulse, star);
	// Foreshortened strings would otherwise merge into one white stripe.
	if (NORMAL.y < .5) {
		vec3 wall = normalize(mat3(MODELVIEW_MATRIX) * NORMAL);
		vec3 eye = PROJECTION_MATRIX[3].w == 0. ? normalize(-VERTEX) : vec3(0.,0.,1.);
		strength *= .09 + .91 * smoothstep(-.05,.72,dot(wall,eye));
	}
	corner = sign(UV);
	vec2 offset = UV * length(MODEL_MATRIX[0].xyz);
	VERTEX.xy += offset * min(1., dusk * 4.);
	// Let the halo touch the front of the glass, keeping depth testing
	// against passers-by and walls. No individual lights or shadows.
	VERTEX.z += abs(offset.x) * .19;
}

void fragment() {
	float rr = dot(corner,corner);
	float edge = max(0.,1.-rr);
	float light = edge * edge * (.44 * exp2(-15. * rr) + .34 * exp2(-4.3 * rr));
	if (star > .5) {
		float rays = max(0.,edge-abs(corner.x * corner.y)*25.);
		light += .29 * rays * rays * rays;
	}
	ALBEDO = mix(COLOR.rgb * COLOR.rgb,COLOR.rgb,.38);
	ALPHA = strength * light;
}
