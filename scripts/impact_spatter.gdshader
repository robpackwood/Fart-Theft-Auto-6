shader_type spatial;
#include "res://scripts/palette.gdshaderinc"

varying vec2 bead;
varying float phase;

void vertex() {
	bead = VERTEX.xz * 2.0;
	phase = float(INSTANCE_ID) * 2.41;
	// Leave a narrow tail behind the moving droplet.
	if (COLOR.g < 0.5) {
		VERTEX.xy *= 0.82 + 0.58 * VERTEX.z;
	}
}

void fragment() {
	vec3 blood = vec3(0.75, 0.037, 0.102);
	if (COLOR.g > 0.5) {
		// When the bead meets the ground, break the outline and pick up
		// the street normal so that even overlapping stains read as flat.
		float rim = 0.79 + 0.078 * sin(bead.x * 9.7 + phase) + 0.065 * cos(bead.y * 11.0 - phase);
		float radius = length(bead);
		if (radius > rim) {
			discard;
		}
		float edge = smoothstep(rim - 0.18, rim, radius);
		blood *= (0.61 + 0.23 * COLOR.r) * (1.0 - 0.26 * edge);
		NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		ROUGHNESS = 0.71 - 0.34 * COLOR.r + 0.18 * edge;
	} else {
		ROUGHNESS = 0.38;
	}
	ALBEDO = art_color(blood);
	SPECULAR = 0.32;
}
