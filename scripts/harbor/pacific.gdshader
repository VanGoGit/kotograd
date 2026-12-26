shader_type sky;
render_mode use_debanding;

uniform vec3 zenith : source_color;
uniform vec3 horizon : source_color;
uniform vec3 sunlight;
uniform float night;
uniform float gold;
uniform bool indoors;

float cell_noise(vec2 p) {
	vec3 q = fract(vec3(p.x, p.y, p.x) * vec3(0.11369,0.1099,0.13787));
	q += dot(q.yzx, q.xyz + 19.19);
	return fract((q.x + q.y) * q.z);
}

// Interpolate over triangles so the cloud banks share the faceted silhouette
// of the island, even when viewed close to the horizon.
float sheet(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = cell_noise(i);
	float b = cell_noise(i+vec2(1.,0.));
	float c = cell_noise(i+vec2(0.,1.));
	float d = cell_noise(i+vec2(1.));
	return a*(1.-max(f.x,f.y)) + d*min(f.x,f.y) + b*max(f.x-f.y,0.) + c*max(f.y-f.x,0.);
}

void sky() {
	vec3 ray = EYEDIR;
	float h = max(0.,ray.y);
	vec3 day = mix(horizon, zenith, smoothstep(0.,1.,pow(h,0.43)));
	vec3 bright = mix(vec3(1.,0.95,0.8),vec3(1.,0.61,0.34),gold);
	float sun = max(dot(ray, sunlight),0.);
	day += bright * (pow(sun,16.)*0.24+smoothstep(0.9988,0.9991,sun)*0.82) * (1.-night);
	vec2 p = ray.xz/max(h,0.035);
	vec2 cloud = p*0.74 + vec2(TIME*0.014,0.);
	float bank = 0.66*sheet(cloud) + 0.34*sheet(cloud*2.7);
	float vapor = smoothstep(0.574,0.607,bank)*smoothstep(0.025,0.15,h)*(1.-smoothstep(0.28,0.66,h));
	vec3 edge = mix(vec3(0.84,0.93,0.96), bright, smoothstep(0.60,0.63,bank));
	day = mix(day,edge,vapor * (0.78-0.72*night));
	if (night > 0.01) {
		vec2 star = ray.xz/(1.+h)*277.;
		float light = step(0.989,cell_noise(floor(star)))*(1.-smoothstep(0.025,0.18,length(fract(star)-0.5)));
		day += night * light * smoothstep(0.01,0.22,h) * vec3(0.92,0.87,0.69);
	}
	COLOR = indoors ? mix(vec3(0.021,0.075,0.10),vec3(0.085,0.24,0.24),max(0.,1.0+ray.y)) : day;
}
