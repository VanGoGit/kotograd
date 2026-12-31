shader_type spatial;
render_mode specular_disabled, diffuse_toon;

uniform float wind;
uniform float hour;
#include "res://scripts/harbor/roof_snow.gdshaderinc"

mat2 turn(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c, s), vec2(-s, c));
}

// Each piece keeps the same alpha byte across its triangles. The keys
// come from houses.py and park.py. Static walls and paving retain 255.
void vertex() {
	local_point = VERTEX;
	int key = int(COLOR.a * 255.0 + 0.5);
	float phase = dot(MODEL_MATRIX[3].xz, vec2(0.47, 0.73));
	float swell = TIME * 2.65 + phase;
	if (key == 1 || key == 2 || key == 71 || key == 72) {
		// Undo the hands' display angles, then show actual town time.
		vec2 center = key > 70 ? vec2(-1.27, 5.23) : vec2(0.0, 3.47);
		bool minutes = (key == 2 || key == 72);
		mat2 spin = turn(minutes ? 0.94 - TAU * fract(hour) : -1.03 - TAU * hour / 12.0);
		VERTEX.xy = center + spin * (VERTEX.xy - center);
		NORMAL.xy = spin * NORMAL.xy;
		if (minutes) { VERTEX.z += 0.006; }
	} else if (key == 3 || key == 4) {
		// Fish weather vanes over the town clock and grain silo.
		vec2 pole = key == 3 ? vec2(0.0, 1.48) : vec2(1.77, -1.778);
		mat2 spin = turn(0.96 * wind + 0.35 * sin(TIME * 1.16 + phase) + 0.08 * sin(swell));
		VERTEX.xz = pole + spin * (VERTEX.xz - pole);
		NORMAL.xz = spin * NORMAL.xz;
	} else if (key == 5 || key == 6) {
		// The scalloped hems pivot at the seam on each side of the shop.
		vec2 outwards = key == 5 ? vec2(0.0, 1.0) : vec2(-1.0, 0.0);
		float flutter = 0.24 + 0.27 * sin(swell + 3.1 * (VERTEX.x + VERTEX.z)) + 0.25 * abs(wind);
		float drop = 1.80 - VERTEX.y;
		VERTEX.xz += outwards * drop * flutter;
		VERTEX.y += drop * 0.5 * flutter * flutter;
	} else if (key == 7 || key == 8) {
		// Steam curls upwards, anchored at the coffee surface.
		float h = VERTEX.y - 3.34;
		float wave = swell + float(key) * 2.4;
		VERTEX.x += h * (wind * 0.38 + 0.15 * sin(wave - 8.0 * h));
		VERTEX.y += h * (0.17 * sin(wave) - 0.11);
	} else if (key == 9) {
		float bend = smoothstep(0.27, 0.88, VERTEX.y);
		VERTEX.x += bend * (0.086 * wind + 0.068 * sin(swell + VERTEX.z * 3.0));
	} else if (key >= 10 && key < 15) {
		// Five water arcs. Highlights flow down each arc into the foam.
		float t = clamp((length(VERTEX.xz) - 0.2) / 0.76, 0.0, 1.0);
		float pulse = swell + float(key) * 1.257;
		VERTEX.y += 0.091 * sin(pulse) * sin(t * PI) + 0.036 * sin(pulse * 3.0) * t;
		float gleam = smoothstep(0.36, 1.0, cos(t * 11.0 - pulse * 3.3));
		COLOR.rgb = mix(COLOR.rgb, vec3(0.94, 1.0, 0.98), gleam * 0.72);
	} else if (key >= 15 && key < 20) {
		// Throw the five separate droplets from the crown into the pool.
		float i = float(key - 15);
		float angle = i * TAU / 5.0 + 0.21;
		vec2 dir = vec2(sin(angle), cos(angle));
		float t = fract(TIME * 1.14 + phase * 0.1 + i * 0.4);
		VERTEX.xz -= dir * 0.55;
		VERTEX.y -= 1.605 + 0.11 * cos(i * 1.72);
		VERTEX *= smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.84, 1.0, t));
		VERTEX.xz += dir * (0.19 + t * 0.84);
		VERTEX.y += 1.53 + 1.48 * t - 2.58 * t * t;
	} else if (key == 20) {
		// The fountain fish rides the central plume and flicks its tail.
		vec2 center = vec2(0.0, 2.01);
		mat2 pitch = turn(0.087 * sin(swell + 0.61));
		VERTEX.xy = center + pitch * (VERTEX.xy - center);
		NORMAL.xy = pitch * NORMAL.xy;
		VERTEX.y += 0.103 * sin(swell);
		VERTEX.z += smoothstep(0.34, 0.92, -VERTEX.x) * 0.14 * sin(2.0 * swell);
	} else if (key == 21) {
		VERTEX.y += 0.093 * sin(swell) + 0.034 * sin(swell * 3.0 + VERTEX.x * 6.0);
	} else if (key == 22) {
		float edge = smoothstep(0.22, 1.02, length(VERTEX.xz));
		VERTEX.y += edge * (0.036 + 0.046 * abs(wind)) * sin(swell + 2.1 * VERTEX.x + VERTEX.z);
	}
}

#include "res://scripts/harbor/gouache.gdshaderinc"

void fragment() {
	vec3 base = painted(COLOR.rgb, UV, UV2) * .94;
	ALBEDO = COLOR.a < .99 ? base : snow_cap(base,(INV_VIEW_MATRIX * vec4(NORMAL,0.)).y,.49);
	ROUGHNESS = .36;
}
