// The repeating coordinates live on the model, not on the screen.
// UV2 points to the centre of one of the 4x4 cells. A zero selects flat paint.
uniform sampler2D gouache : filter_linear_mipmap_anisotropic, repeat_disable;

vec3 print_inks(vec2 uv, vec2 cell) {
	// Each 384px block has 16px of wrap on each side. Differentiate before
	// wrapping, then fade to the base colour before a mip can reach a neighbour.
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float footprint = max(dot(dx,dx),dot(dy,dy));
	float fade = 1.0 - smoothstep(.0012, .0076, footprint);
	const float ratio = 352.0/1536.0;
	return textureGrad(gouache, cell + ratio*(fract(uv)-.5), dx*ratio, dy*ratio).rgb * fade;
}

vec3 pigments(vec3 base, vec3 inks) {
	vec3 shaded = base * (1.0 - inks.r * vec3(.44,.48,.43));
	return mix(shaded, vec3(1.,.96,.81), .32*inks.g);
}

vec3 painted(vec3 base, vec2 uv, vec2 cell) {
	if (cell.x < .1) { return base; }
	vec3 inks = print_inks(uv, cell);
	// У гибискусов и горошка плотная светлая краска, в центре цветка коралловая.
	if (cell.x > .8 && cell.y > .8) {
		vec3 cloth = mix(base * (1. - .32 * inks.r), vec3(1.,.96,.81), inks.g);
		return mix(cloth, vec3(1.,.35,.31), inks.b);
	}
	vec3 spot = cell.y > .5 ? vec3(1.,.8,.24) : vec3(.81,.37,.22);
	return mix(pigments(base, inks), spot, inks.b);
}
