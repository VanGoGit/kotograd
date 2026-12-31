shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform float drift;
uniform float density = 1.;
varying float strength;
varying float phase;

// A fixed seed per instance, independent of the frame rate and the town clock.
vec3 scatter(float id) {
	vec3 v = fract(vec3(id)*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx + 33.33);
	return fract((v.xxy+v.yzz)*v.zyx);
}

void vertex() {
	vec3 seed = scatter(float(INSTANCE_ID)+1.);
	vec3 style = scatter(float(INSTANCE_ID)+4919.);
	phase = style.x*TAU + TIME * (.28+style.z*.65);
	vec3 motion = vec3(drift+.36*sin(phase), -TIME*(.72+style.y*.88), .24*cos(1.7*phase));
	// Wrap at the edges of a box outside the visible sphere. Panning and
	// rotating the camera reveal different flakes without dragging the snow.
	const vec3 box = vec3(29.,24.,29.);
	vec3 offset = (fract(seed + (motion-CAMERA_POSITION_WORLD)/box+.5)-.5)*box;
	float distance_to_eye = length(offset);
	strength = density * (.61 + .38 * style.y) * smoothstep(.9,2.4,distance_to_eye)
		* (1.-smoothstep(10.,14.,distance_to_eye)) * (1.-smoothstep(10.,12.,abs(offset.y)));
	float size = .024 + .059 * style.z * style.z;
	vec3 center = (VIEW_MATRIX * vec4(offset,0.)).xyz;
	VERTEX = center + vec3(VERTEX.xy * size,0.);
}

void fragment() {
	vec2 p = UV*2.-1.;
	float r = length(p);
	float alpha = 1.-smoothstep(.42,.98,r);
	// A six-point crystal comes into focus only when it spans several pixels.
	float detail = 1.-smoothstep(.10,.24,fwidth(p.x));
	if (detail > 0.) {
		float angle = mod(atan(p.y,p.x)+phase, PI/3.)-PI/6.;
		vec2 q = vec2(cos(angle), abs(sin(angle))) * r;
		float arms = min(q.y, abs(q.y-q.x+.38) + max(0.,q.x-.61));
		float crystal = (1.-smoothstep(.052,.15,arms)) * (1.-smoothstep(.81,1.,r));
		alpha = mix(alpha, max(crystal,alpha*.47),detail);
	}
	ALBEDO = vec3(.96,.985,1.);
	ALPHA = alpha*strength;
}
