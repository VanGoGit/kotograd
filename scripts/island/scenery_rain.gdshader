shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float strength = 0.0;
varying float opacity;

void vertex() {
	// Зацикленная область вокруг игрока. Капли не перемещаются вслед за камерой.
	float age = fract(COLOR.b+TIME*(0.82+0.26*COLOR.a));
	vec2 wind = vec2(1.84,0.68);
	vec2 local = mod(COLOR.rg*24.0+age*wind-MODEL_MATRIX[3].xz,24.0)-12.0;
	float tail = VERTEX.y*(0.09+0.135*COLOR.a);
	vec3 offset = vec3(wind.x,-10.0,wind.y)*(-tail*0.1);
	vec3 width = INV_VIEW_MATRIX[0].xyz*(0.009*VERTEX.x);
	VERTEX = vec3(local.x,9.98-10.0*age,local.y)+offset+width;
	opacity = strength*(0.33+0.24*COLOR.a)*(1.0-smoothstep(8.7,11.9,length(local)));
}

void fragment() {
	ALBEDO = vec3(0.68,0.89,1.0);
	ALPHA = opacity;
}
