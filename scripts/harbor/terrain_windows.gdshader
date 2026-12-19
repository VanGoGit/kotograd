shader_type spatial;
render_mode unshaded;

uniform bool occupied;
uniform float dusk;
varying vec3 glass_color;

void vertex() {
	// All faces of the same pane carry the same tag. The address
	// offsets the pattern so neighbouring houses don't look identical.
	float pane = floor(COLOR.a * 255.0 + 0.5);
	vec2 address = MODEL_MATRIX[3].xz;
	float phase = dot(address, vec2(0.319, 0.927)) + pane * 7.11;
	float seed = fract(sin(phase) * 327.91);
	bool on = occupied && (pane < 0.5 || seed < 0.60);
	vec3 sky = vec3(0.451,0.736,0.775);
	vec3 inside = fract(sin(phase + 2.67) * 219.52) < 0.7 ?
		vec3(1.0,0.803,0.428) : vec3(1.0,0.902,0.652);
	vec3 evening = on ? inside : vec3(0.152,0.236,0.333);
	glass_color = mix(sky, evening, smoothstep(0.08,0.42,dusk));
}

void fragment() {
	ALBEDO = glass_color;
}
