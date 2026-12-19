shader_type spatial;
render_mode specular_disabled;
#include "res://scripts/harbor/plots.gdshaderinc"
varying vec2 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}

void fragment() {
	vec3 base = COLOR.rgb;
	if (COLOR.a < 0.99) {
		float pools = sin(0.89*p.x + sin(1.24*p.y)) + sin(1.1*p.y + 0.48*p.x);
		base *= 0.94 + 0.05*smoothstep(-0.15, 0.05, pools);
		float radius = COLOR.a * 2.;
		vec2 local = mod(p, vec2(3.2)) - 1.6;
		float shade = 1.0 - smoothstep(0.55*radius, radius+0.001, length(local));
		base *= mix(vec3(1.), vec3(0.54, 0.65, 0.79), shade);
	}
	ALBEDO = plots(base, p / 3.2, 1.0);
	ROUGHNESS = 1.;
}
