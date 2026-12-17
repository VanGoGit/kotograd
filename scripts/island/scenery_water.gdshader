shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float evening;
varying vec3 local;

void vertex() {
	local = VERTEX;
	if (VERTEX.y < 0.53) {
		VERTEX.y += 0.074*sin(TIME*6.4+VERTEX.x*6.5+VERTEX.z*4.4);
	} else {
		VERTEX.z += 0.023*sin(11.0*VERTEX.x+TIME*4.0);
	}
}

void fragment() {
	// Расстояние от верхней кромки пропорционально квадрату времени падения воды.
	float fall = sqrt(max(0.0,4.28-local.y));
	float x = local.x + 0.023*sin(fall*5.0-4.0*TIME);
	float lane = floor(x*14.0);
	float threads = 0.5+0.5*sin(6.7*lane+fall*8.0-17.5*TIME);
	float white = smoothstep(0.87,0.99,threads)*0.58;
	white += smoothstep(0.74,0.89,abs(x))*0.6;
	white += 1.0-smoothstep(0.43,1.26,local.y);
	vec3 water = mix(vec3(0.13,0.70,0.89),vec3(0.48,0.88,0.94),threads);
	ALBEDO = mix(water,vec3(0.92,1.0,0.99),clamp(white,0.0,1.0))*mix(vec3(1.0),vec3(0.46,0.61,0.81),evening);
}
