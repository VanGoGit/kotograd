shader_type spatial;
render_mode unshaded, cull_back;

// Width and opening of the mouth, whisker lift, joy.
uniform vec4 muzzle = vec4(1.,1.,0.,0.);
// Eyelid stroke compensation, ear flicks, night lighting.
uniform vec4 expression = vec4(1.,0.,0.,0.);

void vertex() {
	// Part IDs in art/blender/cats.py. Draw the silhouette after the pose.
	int part = int(round(COLOR.a*255.));
	float side = sign(VERTEX.x);
	if (part < 128) {
		// Flatten the arches without losing the ink at the bottom of a blink.
		float centre = (float(part)-64.)*0.001;
		VERTEX.y = centre + (VERTEX.y-centre)*expression.x;
	} else if (part == 128) {
		float ear = side < 0. ? expression.y : expression.z;
		float bend = smoothstep(.19,.57,VERTEX.y)*ear;
		VERTEX.xy += vec2(side*.069,-.064)*bend;
	} else if (part == 129) {
		float tip = smoothstep(.43,.68,abs(VERTEX.x));
		VERTEX.y += muzzle.z*tip*.077;
		VERTEX.z += muzzle.z*tip*.033;
	} else if (part == 130) {
		vec2 blush = vec2(side*.343,-.106);
		VERTEX.xy += (VERTEX.xy-blush)*muzzle.w*.26;
		VERTEX.y += muzzle.w*.019;
	} else if (part == 131) {
		VERTEX.y += muzzle.z*.008;
	} else if (part == 132 || part == 133) {
		// Fold the tongue away inside the mouth before the lips close.
		if (part == 133) {
			float tongue = smoothstep(.39,.71,muzzle.y);
			VERTEX.xy = mix(vec2(0.,-.17),VERTEX.xy,tongue);
		}
		float lip = abs(abs(VERTEX.x)-.052)*.28-.014;
		VERTEX.x *= muzzle.x;
		VERTEX.y = -.108 + (VERTEX.y+.108)*muzzle.y + lip*max(0.,1.-muzzle.y);
		VERTEX.z -= max(0.,-.12-VERTEX.y)*.27;
	}
}

#include "res://scripts/harbor/gouache.gdshaderinc"

void fragment() {
	ALBEDO = painted(COLOR.rgb, UV, UV2) * mix(vec3(1.),vec3(.69,.73,.88),expression.w);
}
