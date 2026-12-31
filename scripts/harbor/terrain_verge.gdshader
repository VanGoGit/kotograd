shader_type spatial;
render_mode specular_disabled, cull_disabled;
uniform bool winter = false;

// The alpha byte is a motion key, never opacity. An entire beach fits
// in the same opaque draw as the grasses and flowers of its chunk.
void vertex() {
	float key = COLOR.a;
	if (key >= 0.60 && key < 0.95) {
		float beat = TIME * 1.03 + key * 59.0;
		float sidestep = clamp(sin(beat) * 2.0, -1.0, 1.0);
		VERTEX.x += 0.29 * sidestep;
		VERTEX.y += 0.014 * abs(sin(beat * 15.0)) * (1.0 - abs(sidestep));
	} else if (key < 0.20) {
		float breeze = TIME * 1.87 + VERTEX.x * .82 + VERTEX.z * .54;
		float flex = smoothstep(.0,.145,key);
		VERTEX.xz += vec2(.051*sin(breeze),.021*cos(breeze*1.35))*flex;
		if (winter) {
			// Иней гуще у кончиков листьев и на лепестках.
			COLOR.rgb = mix(COLOR.rgb,vec3(.94,.985,1.),.3 + .56*flex);
		}
	} else if (winter) {
		COLOR.rgb = mix(COLOR.rgb,vec3(.75,.87,.98),.28 + .66*smoothstep(.15,.83,NORMAL.y));
	}
}

void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
}
