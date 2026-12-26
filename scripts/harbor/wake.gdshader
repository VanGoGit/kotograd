shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// A single local waterline patch follows the heading, never the roll.
// Break the outside crests into brush strokes and trail bubbles inboard.
varying vec2 stern;

void vertex() {
	stern = vec2(VERTEX.x,-VERTEX.z);
}

float stroke(float d, float r, float aa) {
	return 1.-smoothstep(max(0.,r-aa),r+aa,abs(d));
}

void fragment() {
	float x = abs(stern.x);
	float y = stern.y;
	float t = TIME*1.6;
	float phase = y-t;
	float chop = sin(phase*6.+stern.x*3.1)+.46*sin(phase*13.-stern.x*4.);
	float edge = .224+y*.37+.042*chop;
	float d = x-edge;
	float aa = max(.009,fwidth(d)*.7);
	float start = smoothstep(.2,.76,y);
	float end = 1.-smoothstep(1.35,3.55,y-.19*chop);
	float broken = smoothstep(-1.,.42,chop+.61-.21*y);
	float curl = stroke(d,.026+.051*broken,aa)*(.38+.62*broken);
	float inner = stroke(d+.14+.055*chop,.031,aa)*smoothstep(-.3,.77,-chop);
	float wash = stroke(d+.112,.156+.048*y,aa)*.44;
	// Staggered dot rows are carried aft at different rates.
	vec2 cells = vec2(x*8.,phase*4.8 + sin(stern.x*13.));
	vec2 q = fract(cells)-.5;
	float seed = sin(dot(floor(cells),vec2(8.7,2.1)));
	float drops = stroke(length(q),.13+.10*seed,aa*4.);
	drops *= smoothstep(-.65,-.13,d)*(1.-smoothstep(-.06,.08,d))*smoothstep(-.23,.27,seed);
	float foam = max(max(curl,inner),drops*.92);
	ALBEDO = mix(vec3(.43,.88,.90),vec3(.99,1.,.934),foam);
	ALPHA = start*end*clamp(wash+foam,0.,.94);
}
