shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://scripts/harbor/plots.gdshaderinc"

uniform sampler2D depth_map : filter_linear, repeat_disable;
uniform vec2 coast_size;
uniform float dusk;
varying vec2 p;

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float t = TIME * 0.73;
	// Distance to dry land, from an 8-bit chamfer map. The two bands
	// travel up every beach, including the bays carved by the player.
	vec2 uv = p / coast_size;
	float d = texture(depth_map, uv).r * 7.96875;
	d += length((uv - clamp(uv, 0.0, 1.0)) * coast_size) * 0.3125;
	float wave = sin(1.23 * p.y + sin(p.x * 0.77) + t) +
			0.53 * sin(p.x * 1.77 + p.y + 1.63 * t);
	float depth = max(0.0, d - 0.45 + wave * 0.042);
	vec3 water = mix(vec3(0.56,0.90,0.79), vec3(0.09,0.73,0.72), smoothstep(0.06,1.3,depth));
	water = mix(water, vec3(0.095,0.49,0.685), smoothstep(0.9,6.6,depth));
	float ribbon = depth + 0.117 * sin(t * 1.3 + p.x * 0.31 + p.y * 0.14);
	float foam = 1.0 - smoothstep(0.215,0.28,ribbon);
	foam += 0.55 * (1.0 - smoothstep(0.012,0.045,abs(ribbon - 0.44))) * smoothstep(-0.2,0.4,wave);
	// Long glints break up at grazing angles and fade in the distance.
	float visibility = 1.0 - smoothstep(0.065,0.32,fwidth(p.y) + fwidth(p.x));
	float glints = sin(6.7 * p.y + t + wave) + sin(1.9 * p.x + 1.6 * p.y - t);
	water += 0.017 * wave + 0.012 * sin(p.y * 2.4 + p.x * 0.41 + t);
	float dash = smoothstep(1.60,1.83,glints);
	water = mix(water,vec3(1.0,0.98,0.85), visibility * dash * 0.76);
	water = mix(water,vec3(0.96,1.0,0.88),0.4 * (1.-smoothstep(0.025,0.055,abs(ribbon-0.76))) * smoothstep(0.4,1.3,wave));
	water = mix(water, vec3(0.94,1.0,0.92), 0.82 * foam);
	// The sea extends past the last buildable cell on all four sides.
	vec2 margin = min(uv, 1.0 - uv);
	water = plots(water, p / 3.2, 0.52 * step(0.0, min(margin.x, margin.y)));
	ALBEDO = mix(water,water * vec3(0.29,0.36,0.59), dusk);
}
