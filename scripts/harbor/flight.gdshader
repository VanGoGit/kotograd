shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_toon;

// Part tags come from wildlife.py. The phase belongs to the particle,
// so a reused slot or a camera cut never resets a wingbeat.
uniform bool balloon;
mat2 turn(float a) {
	float c = cos(a), s = sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}

void vertex() {
	int part = int(COLOR.a*255. + .5);
	float phase = INSTANCE_CUSTOM.w * TAU;
	float side = sign(VERTEX.x);
	if (part == 1) {
		// A delayed wrist stroke rounds the end of the downbeat.
		float wrist = sin(phase-1.05)*.35 - .09;
		float shoulder = sin(phase)*.46 + .08;
		vec2 hinge = vec2(.303*side,.098);
		if (abs(VERTEX.x) > .3031) {
			mat2 rotation = turn(wrist*side);
			VERTEX.xy = hinge + rotation*(VERTEX.xy-hinge);
			NORMAL.xy = rotation*NORMAL.xy;
		}
		vec2 joint = vec2(.052*side,.044);
		mat2 lift = turn(shoulder*side);
		VERTEX.xy = joint + lift*(VERTEX.xy-joint);
		NORMAL.xy = lift*NORMAL.xy;
	} else if (part == 2) {
		float beat = .53 + .66*sin(phase) + .05*cos(2.*phase);
		mat2 rotation = turn(side*beat);
		VERTEX.xy = rotation*VERTEX.xy;
		NORMAL.xy = rotation*NORMAL.xy;
		if (COLOR.b > .53) {
			COLOR.rgb *= INSTANCE_CUSTOM.rgb;
		}
	} else if (balloon) {
		if (part == 4) {
			float d = max(-VERTEX.y-.203,0.);
			VERTEX.xz += d*vec2(.31*sin(phase-d*10.), .22*cos(phase-d*6.));
		} else if (part != 3) {
			COLOR.rgb *= INSTANCE_CUSTOM.rgb;
		}
	}
}

void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.;
}
