shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float evening = 0.0;
uniform vec2 island_radii;
varying vec2 world;

void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment(){
	vec2 p = world;
	float t = TIME * 0.82;
	float coast = length(p / island_radii) + 0.008*sin(p.x*3.1+t) + 0.012*sin(p.y*2.7-t);
	vec3 deep = vec3(0.06,0.56,0.80);
	vec3 aqua = vec3(0.15,0.82,0.83);
	vec3 water = mix(aqua,deep,smoothstep(1.05,2.1,coast));
	float roll = sin(84.0*coast-2.0*t);
	water = mix(water,vec3(0.76,1.0,0.91), (1.0-smoothstep(1.03,1.19,coast))*(0.39+roll*0.19));
	float waves = sin(p.y*7.0+sin(p.x*2.0+t)+t)+sin(p.x*2.8-p.y*1.6+t);
	water += vec3(0.32,0.17,0.13)*smoothstep(1.75,1.97,waves);
	water += 0.035*floor(sin(0.62*p.x+sin(1.8*p.y+t))+sin(p.y*1.3));
	ALBEDO = mix(water,water*vec3(0.28,0.38,0.61),evening);
}
