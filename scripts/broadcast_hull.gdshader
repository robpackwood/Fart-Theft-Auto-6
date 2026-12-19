shader_type spatial;
varying vec3 local;
void vertex() {
	local = VERTEX;
}

void fragment() {
	float x = abs(local.x);
	float label = 1.0 - smoothstep(0.209, 0.215, x);
	float stripe = smoothstep(0.21, 0.22, x) - smoothstep(0.246, 0.256, x);
	float top = smoothstep(-0.22, 0.41, local.y);
	vec3 hull = mix(vec3(0.69, 0.037, 0.20), vec3(1.0, 0.36, 0.19), top);
	hull = mix(hull, vec3(1.0, 0.86, 0.53), stripe);
	hull = mix(hull, vec3(0.12, 0.09, 0.25), label);
	float gloss = 1.0 - smoothstep(0.027, 0.039, abs(local.y - 0.31));
	ALBEDO = hull + gloss * (1.0 - label) * 0.14;
	EMISSION = hull * 0.28;
	ROUGHNESS = 0.69;
}

#include "res://scripts/cartoon_light.gdshaderinc"
