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
	// A shared travelling gust moves through adjacent clumps. Keep
	// the planted end in place as the individual blades flutter.
	float gust=sin(.83*TIME+.64*world.z+.96*world.x);
	VERTEX.xz += vec2(MODEL_MATRIX[0].x, MODEL_MATRIX[2].x) * VERTEX.y * (.17*wave+.31*gust);
	float dry = smoothstep(.42, 1.22, UV.x + .26 * patch);
	vec3 tip = mix(vec3(.41,.61,.23), vec3(.79,.76,.38), dry);
	vec3 root = vec3(.235,.36,.123);
	if (UV.x>1.5) {
		root=vec3(.14,.27,.068);
		tip=vec3(UV.x-2.,.638+.12*patch,.186);
	} else {
		float tuft=.5+.5*sin(17.*world.x+sin(19.*world.z))*.81;
		VERTEX.y*=.79+.33*tuft;
		tip*=.93+.16*tuft;
	}
	float light=smoothstep(-.68,.74,patch)*.26;
	COLOR.rgb = art_color(mix(root, tip, UV.y))*(.77+light);
	COLOR.rgb *= mix(vec3(.83,1.01,1.14),vec3(1.15,.98,.81),dry);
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
