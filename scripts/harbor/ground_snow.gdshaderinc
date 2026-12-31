// Одна волна снега переходит с газона на плитку и обочины.
// Все размеры в метрах, рисунок остаётся на месте при движении камеры.
float snowdrift(vec2 p, float pixel) {
	vec2 banks = sin(p * vec2(.91,1.22) + .84 * sin(p.yx * vec2(1.43,.88)));
	vec2 ripples = sin(vec2(2.84*p.x + 2.61*p.y, 4.73*p.y - 1.65*p.x) + 2.7 * banks);
	// В обзоре острова убираем мелкую рябь до появления муара.
	float wash = .8 * (banks.x + banks.y);
	wash += dot(ripples, vec2(.23,.12)) * (1. - smoothstep(.08,.47,pixel));
	return wash * (1. - smoothstep(.22,1.1,pixel));
}

vec3 powder(float drift, vec3 inks) {
	// Широкая синяя тень, узкая кромка и светлый гребень.
	float bank = .54 * smoothstep(-1.47,-.08,drift) + .23 * smoothstep(.12,.34,drift);
	bank += .23 * smoothstep(.04,1.51,drift);
	vec3 snow = mix(vec3(.62,.74,.905), vec3(.812,.855,.912), bank);
	snow -= inks.r * vec3(.43,.34,.21);
	return mix(snow, vec3(.95,.97,1.), inks.g);
}
