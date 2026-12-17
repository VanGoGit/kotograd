shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float evening = 0.0;
uniform float rain = 0.0;
uniform vec2 island_radii;
varying vec2 world;

void vertex(){
	// У берега сетка волн плотнее, чем на горизонте.
	vec2 q = VERTEX.xz / 140.0;
	VERTEX.xz *= 0.40 + 0.60*q*q;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float swell = sin(dot(world,vec2(0.82,0.64))+1.64*TIME);
	float chop = sin(dot(world,vec2(-1.32,1.55))+2.6*TIME);
	VERTEX.y += (swell*0.045+chop*0.022)*(1.0+rain*0.75);
}

void fragment(){
	vec2 p = world;
	float t = TIME * 0.82;
	float coast = length(p / island_radii) + 0.008*sin(p.x*3.1+t) + 0.012*sin(p.y*2.7-t);
	vec3 deep = vec3(0.06,0.56,0.80);
	vec3 aqua = vec3(0.15,0.82,0.83);
	vec3 water = mix(aqua,deep,smoothstep(1.05,2.1,coast));
	float roll = sin(84.0*coast+2.0*t);
	water = mix(water,vec3(0.76,1.0,0.91), (1.0-smoothstep(1.03,1.19,coast))*(0.39+roll*0.19));
	float edge = 1.063 + 0.011*sin(t*1.7+world.x*0.9);
	float foam = 1.0-smoothstep(0.0,0.009,abs(coast-edge));
	water = mix(water,vec3(0.96,1.0,0.99),foam*0.84);
	float waves = sin(p.y*7.0+sin(p.x*2.0+t)+t)+sin(p.x*2.8-p.y*1.6+t);
	water += vec3(0.32,0.17,0.13)*smoothstep(1.75,1.97,waves);
	water += 0.047*(sin(0.62*p.x+sin(1.8*p.y+t))+sin(p.y*1.3));
	water = mix(water,water*0.65+vec3(0.10,0.06,0.05),rain);
	ALBEDO = mix(water,water*vec3(0.28,0.38,0.61),evening);
}
