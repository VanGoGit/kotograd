shader_type spatial;
render_mode specular_disabled;

uniform sampler2D prints : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 accent : source_color;
uniform vec2 room_scale = vec2(1.0);

// The room is opaque. COLOR.a holds the Finish index from room_model.gd.
const int PAPER = 1;
const int GRAIN = 2;
const int QUILT = 3;
const int TILE = 4;
const int PANEL = 5;
const int LIGHTHOUSE = 6;
const int MENU = 7;
const int REEF = 8;
const int CAPTAIN = 9;
const int BOAT = 10;
const int PLANK = 11;
const int MAT = 12;
const int SEA = 13;
const int GLASS = 14;

varying flat int finish;
varying vec2 plane;

void vertex() {
	finish = int(COLOR.a * 255.0 + 0.5);
	vec3 n = abs(NORMAL);
	plane = n.y > max(n.x, n.z) ? VERTEX.xz :
			vec2(n.x > n.z ? VERTEX.z : VERTEX.x, -VERTEX.y);
}

// Derivatives before wrapping keep the mip level constant across tile edges.
float mask_at(vec2 p, float x, float width) {
	vec2 scale = vec2(width - 6.0, 250.0) / vec2(1024.0, 768.0);
	vec2 uv = vec2(x + 3.0, 3.0) / vec2(1024.0, 768.0) + fract(p) * scale;
	return 1.0 - textureGrad(prints, uv, dFdx(p) * scale, dFdy(p) * scale).r;
}

void fragment() {
	vec3 paint = COLOR.rgb;
	if (finish == PAPER) {
		float paper = mask_at(plane / 0.92 + vec2(0.0, 0.32), 0.0, 256.0);
		paint = mix(paint, accent, paper * 0.49);
	} else if (finish == GRAIN || finish == PLANK) {
		vec2 p = plane / vec2(3.1, 1.32) + vec2(0.0, 0.5);
		// Different offsets for the 44 cm boards. Keep tables continuous.
		if (finish == PLANK) {
			p.x += floor(plane.y / 0.44 + 0.5) * 0.38197;
		}
		float grain = mask_at(p, 512.0, 512.0);
		paint *= 1.0 - grain * vec3(0.33, 0.53, 0.60);
	} else if (finish == QUILT) {
		float stitch = mask_at(plane / 0.75, 256.0, 256.0);
		paint = mix(paint, vec3(1.0, 0.90, 0.65), stitch * 0.75);
	} else if (finish == TILE) {
		vec2 tile = abs(fract(plane / 0.6 + 0.5) - 0.5);
		float diamond = smoothstep(0.79, 0.83, tile.x + tile.y);
		float rim = smoothstep(0.43, 0.45, max(tile.x, tile.y));
		paint = mix(paint * (1.0 - 0.10 * rim), vec3(0.18, 0.51, 0.54), diamond * 0.74);
	} else if (finish == PANEL) {
		float strip = fract(plane.x / 0.34);
		paint *= 0.86 + 0.15 * smoothstep(0.0, 0.09, strip) + 0.11 * smoothstep(0.89, 0.98, strip);
	} else if (finish >= LIGHTHOUSE && finish <= BOAT) {
		// Lower atlas rows. Picture corners carry (0,0) to (1,1) in red and green.
		float x = finish == BOAT ? 768.0 : (finish == LIGHTHOUSE || finish == REEF ? 0.0 : 512.0);
		vec2 origin = vec2(x, finish <= MENU ? 256.0 : 512.0);
		vec2 size = vec2(finish < CAPTAIN ? 512.0 : 256.0, 256.0);
		paint = texture(prints, (origin + 4.0 + COLOR.rg * (size - 8.0)) / vec2(1024.0, 768.0)).rgb;
	} else if (finish == MAT) {
		vec2 mat = (plane / room_scale - vec2(0.0, 2.733)) / vec2(1.34, 1.48) + vec2(0.5, 0.25);
		paint = mix(paint, vec3(1.0, 0.93, 0.79), mask_at(mat, 0.0, 256.0) * 1.35);
	} else if (finish == SEA) {
		float ripple = mask_at(plane / vec2(1.4, 0.62), 512.0, 512.0);
		paint = mix(paint, vec3(0.91, 1.0, 0.98), ripple * 1.45);
	} else if (finish == GLASS) {
		vec2 cell = (plane - vec2(0., .49))/.58 + vec2(.5, 0.);
		vec2 tile = abs(fract(cell)-.5);
		float glow = .5 + .5*sin(dot(floor(cell),vec2(.93,1.34)) - TIME*2.4);
		float edge = smoothstep(.34,.48,max(tile.x,tile.y));
		paint = mix(paint,vec3(1.,.94,.76),glow*.21) * (1.-.33*edge);
		EMISSION = paint * (.03 + .21*glow);
	}
	ALBEDO = paint;
	ROUGHNESS = 1.0;
}
