// Маска привязана к модели. Белая кромка остаётся на месте и на ветру,
// и при повороте дома или добавлении этажа.
uniform bool winter = false;
varying vec3 local_point;

vec3 snow_cap(vec3 base, float up, float level) {
	if (!winter || up < .24 || local_point.y < level) { return base; }
	vec2 p = local_point.xz;
	float bank = sin(3.21*p.x + 1.74*p.y) + .58*sin(5.38*p.y - 2.67*p.x);
	float frost = up + .093 * bank + .043 * sin(p.x*11. + 3.2*p.y);
	float amount = smoothstep(.34,.71,frost);
	vec3 snow = mix(vec3(.58,.71,.9),vec3(.86,.91,.985),smoothstep(.53,1.03,frost));
	return mix(base, snow, amount*.94);
}
