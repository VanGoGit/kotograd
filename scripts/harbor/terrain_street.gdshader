shader_type spatial;
render_mode specular_disabled, diffuse_toon;
#include "res://scripts/harbor/gouache.gdshaderinc"
#include "res://scripts/harbor/ground_snow.gdshaderinc"

uniform bool winter = false;
varying vec2 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}

// Расстояние от разделительной линии к бордюру. На повороте
// дуга радиуса 1.6 м центрируется в углу клетки, как в Roads._bend.
float road_snow(vec2 point, int mark, float drift, float pixel) {
	int mask = mark & 15;
	bool express = (mark & 16) != 0;
	vec2 q = mod(point,vec2(3.2)) - 1.6;
	float d;
	if (mask == 3 || mask == 6 || mask == 12 || mask == 9) {
		vec2 center = vec2((mask & 2) != 0 ? 1.6 : -1.6, (mask & 1) != 0 ? 1.6 : -1.6);
		d = abs(length(q - center) - 1.6);
	} else {
		// На перекрёстках не кладём сугроб поперёк проезда.
		float x = max((mask & 2) == 0 ? q.x : -1.6, (mask & 8) == 0 ? -q.x : -1.6);
		float z = max((mask & 1) == 0 ? q.y : -1.6, (mask & 4) == 0 ? -q.y : -1.6);
		d = max(x,z);
	}
	float curb = (express ? 1.51 : 1.42) - d;
	float ridge = 1. - smoothstep(.06,.34,curb - .12 * drift);
	float lane = express ? abs(mod(abs(d) - .1,.6) - .3) : abs(abs(d) - .6);
	float tyre = abs(lane - (express ? .23 : .41));
	float tracks = smoothstep(.042,.102,tyre + .017*drift);
	tracks = mix(tracks,.8,smoothstep(.025,.15,pixel));
	return mix((.19 + .063*drift) * tracks,.95,ridge);
}

void fragment() {
	// Paint only pavement and tarmac, leaving the road markings and mosaics clean.
	vec3 tint = COLOR.rgb;
	if (COLOR.a < .75) {
		bool road = COLOR.a < .375;
		vec3 inks = print_inks(p / (road ? 4.0 : 2.4), vec2(road ? .875 : .625, .125));
		tint = pigments(tint, inks);
		// У глаза рыбки в мозаике тот же пигмент, что у дороги, без маски выездов.
		if (winter && (!road || COLOR.a < .125)) {
			vec2 width = fwidth(p);
			float pixel = max(width.x,width.y);
			float drift = snowdrift(p,pixel) + inks.g - inks.r;
			float cover;
			if (road) {
				cover = road_snow(p,int(round(COLOR.a * 255.)),drift,pixel);
			} else {
				cover = .24 + .71 * smoothstep(-.18,.27,drift);
				// На дорожках с рисунком плитка проглядывает чаще.
				if (COLOR.a < .56) { cover = .59 + .41*cover; }
			}
			tint = mix(tint,powder(drift,inks),cover);
		}
	} else if (winter && COLOR.a < .875) {
		// В швах между камнями снег лежит дольше.
		vec2 width = fwidth(p);
		float drift = snowdrift(p,max(width.x,width.y));
		tint = mix(tint,vec3(.62,.71,.83),.2 + .74 * smoothstep(-.72,.04,drift));
	}
	ALBEDO = tint * .94;
	ROUGHNESS = .36;
}
