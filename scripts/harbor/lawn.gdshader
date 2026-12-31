shader_type spatial;
render_mode specular_disabled;
#include "res://scripts/harbor/plots.gdshaderinc"
#include "res://scripts/harbor/gouache.gdshaderinc"
#include "res://scripts/harbor/ground_snow.gdshaderinc"
uniform bool winter = false;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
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
		vec2 width = fwidth(p);
		float pixel = max(width.x,width.y);
		inks *= 1. - .82 * smoothstep(.028, .128, pixel);
		float radius = mod(mark, 32.) / 16.;
		vec2 local = mod(p, vec2(3.2)) - 1.6;
		float shade = 1.0 - smoothstep(0.55*radius, radius+0.001, length(local));
		if (winter) {
			// При стройке сквозь снег лучше виден тип участка.
			float soil_tint = show_plots ? .38 : (rock ? .24 : (sand ? .19 : .07));
			base = mix(powder(snowdrift(p,pixel), inks), base, soil_tint);
			// Редкие блики кристаллов видны только вблизи.
			vec2 d = abs(fract(.63 * p + .21 * drift) - .5);
			float star = 1. - smoothstep(.022,.055, max(d.x,d.y) + 4. * min(d.x,d.y));
			float glint = smoothstep(.3,.96,sin(TIME * 1.58 + dot(p,vec2(2.27,3.83))));
			glint *= (1. - shade) * (1. - smoothstep(.009,.042,pixel));
			EMISSION = vec3(.23,.23,.21) * (star + inks.b * .48) * glint;
		} else {
			base = pigments(base, inks);
			base = mix(base, sand ? vec3(1.,.51,.36) : vec3(1.,.78,.24), inks.b * .86);
			float pools = sin(0.89*p.x + sin(1.24*p.y)) + sin(1.1*p.y + 0.48*p.x);
			base *= 0.94 + 0.05*smoothstep(-0.15, 0.05, pools);
		}
		base *= mix(vec3(1.), vec3(0.54, 0.65, 0.79), shade);
	} else if (winter) {
		// Кромка снега по берегу. У самой воды видна мокрая глина.
		float lip = smoothstep(-.18,-.07,world_pos.y + .04 * sin(4. * (p.x + p.y)));
		float up = smoothstep(.06,.61,dot(NORMAL,VIEW_MATRIX[1].xyz));
		base = mix(base * vec3(.82,.88,.96),vec3(.76,.87,.96),lip * up);
	}
	ALBEDO = plots(base, p / 3.2, 1.0);
	ROUGHNESS = 1.;
}
