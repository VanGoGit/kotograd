shader_type spatial;
render_mode specular_disabled;
#include "res://scripts/harbor/plots.gdshaderinc"
#include "res://scripts/harbor/gouache.gdshaderinc"
varying vec2 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}

void fragment() {
	vec3 base = COLOR.rgb;
	if (COLOR.a < 0.99) {
		float mark = round(COLOR.a * 255.);
		float soil = floor(mark / 32.);
		bool sand = soil == 2.;
		bool rock = soil == 4.;
		vec2 cell = vec2(sand ? .375 : (rock ? .625 : .125), .125);
		// Смещаем рисунок непрерывно через границы клеток, чтобы цветы
		// и ракушки на общем плане не выстраивались в прямые ряды.
		vec2 drift = sin(p.yx * vec2(.37,.28) + p * vec2(.09,.12));
		vec2 sample_position = p + .82 * drift;
		vec3 inks = print_inks(sample_position / (sand ? 5. : (rock ? 2.4 : 7.)), cell);
		vec2 pixel = fwidth(p);
		inks *= 1. - .82 * smoothstep(.028, .128, max(pixel.x, pixel.y));
		base = pigments(base, inks);
		base = mix(base, sand ? vec3(1.,.51,.36) : vec3(1.,.78,.24), inks.b * .86);
		float pools = sin(0.89*p.x + sin(1.24*p.y)) + sin(1.1*p.y + 0.48*p.x);
		base *= 0.94 + 0.05*smoothstep(-0.15, 0.05, pools);
		float radius = mod(mark, 32.) / 16.;
		vec2 local = mod(p, vec2(3.2)) - 1.6;
		float shade = 1.0 - smoothstep(0.55*radius, radius+0.001, length(local));
		base *= mix(vec3(1.), vec3(0.54, 0.65, 0.79), shade);
	}
	ALBEDO = plots(base, p / 3.2, 1.0);
	ROUGHNESS = 1.;
}
