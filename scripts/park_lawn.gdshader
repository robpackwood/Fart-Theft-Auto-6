shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	float range_m = distance(world, CAMERA_POSITION_WORLD);
	float fade = 1. - smoothstep(13., 32., range_m);
	float patch = sin(world.x * 2.1 + sin(world.z * 1.7)) * cos(world.z * 3.7 + world.x);
	float wave = sin(TIME * 1.77 + world.x * 1.8 + world.z * 1.1);
	VERTEX.y *= fade * (1. + patch * .28);
	VERTEX.xz += vec2(MODEL_MATRIX[0].x, MODEL_MATRIX[2].x) * VERTEX.y * wave * .17;
	float dry = smoothstep(.42, 1.22, UV.x + .26 * patch);
	vec3 tip = mix(vec3(.41,.61,.23), vec3(.79,.76,.38), dry);
	vec3 root = vec3(.235,.36,.123);
	COLOR.rgb = art_color(mix(root, tip, UV.y));
}

void fragment() {
	// Keep both faces lit by the upward-facing canopy normal.
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = COLOR.rgb;
	AO = .8 + .2 * UV.y;
	ROUGHNESS = .87;
	SPECULAR = .13;
	BACKLIGHT = ALBEDO * .28;
}
