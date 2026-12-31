shader_type spatial;
render_mode specular_disabled, depth_draw_never;
#include "res://scripts/harbor/ground_snow.gdshaderinc"
varying vec2 pad;
varying float cover;

void vertex() {
	pad = VERTEX.xz;
	// На открывшейся плитке остаётся лишь лёгкий отпечаток.
	cover = COLOR.r > .5 ? .23 + .77 * smoothstep(-.18,.27,snowdrift(MODEL_MATRIX[3].xz,0.)) : 1.;
}

void fragment() {
	// +Z совпадает с направлением шага. Две пары пальцев и мягкая пятка.
	vec2 p = vec2(abs(pad.x),pad.y);
	float toes = min(length((p - vec2(.194,.49))*vec2(1.,.82)),
			length((p - vec2(.555,.285))*vec2(1.,.84))) - .161;
	float heel = min(length((p - vec2(.169,-.31))*vec2(1.,1.16)) - .362,
			length(p - vec2(0.,-.16)) - .329);
	float d = min(toes,heel);
	float aa = clamp(fwidth(d)*.54,.034,.22);
	float hollow = 1. - smoothstep(-aa,aa,d);
	float rim = 1. - smoothstep(.034-aa,.094+aa,d - .047*(pad.y-pad.x));
	vec3 inside = mix(vec3(.435,.62,.825),vec3(.24,.412,.67),smoothstep(-.26,-.04,d));
	ALBEDO = mix(vec3(.94,.97,1.),inside,hollow);
	ALPHA = COLOR.a * cover * mix(.44,.67,hollow) * rim;
	ROUGHNESS = 1.;
}
