shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://scripts/palette.gdshaderinc"
uniform float clock = 0.0;
varying flat float age;
varying flat float foot_side;

void vertex() {
	age = clamp((clock-INSTANCE_CUSTOM.r)/.82,0.,1.);
	foot_side = INSTANCE_CUSTOM.g;
	if (age>=1.) VERTEX = vec3(0.);
}

void fragment() {
	vec2 contact = (UV - vec2(0.5)) * vec2(2.55, 2.0);
	float radius = length(contact);
	float ripple_age = min(age * 1.9, 1.0);
	float outer = 1.0 - smoothstep(0.015, 0.095, abs(radius - (0.20 + ripple_age * 0.71)));
	float inner = 1.0 - smoothstep(0.012, 0.063, abs(radius - (0.08 + ripple_age * 0.47)));
	float splash = (1.0 - smoothstep(0.02, 0.17, radius)) * (1.0 - smoothstep(0.01, 0.27, ripple_age));
	float outline_fade = 1.0 - smoothstep(0.39, 1.0, ripple_age);
	vec2 shoe = vec2(contact.x * foot_side, contact.y);
	float toe = 1.0 - smoothstep(0.84, 1.06, length((shoe - vec2(0.026, 0.15)) / vec2(0.151, 0.19)));
	float heel = 1.0 - smoothstep(0.79, 1.04, length((shoe - vec2(-0.024, -0.16)) / vec2(0.111, 0.136)));
	float tread = smoothstep(0.08, 0.28, abs(fract(shoe.y * 17.0 + abs(shoe.x) * 2.9) - 0.5));
	float print_alpha = max(toe, heel) * tread * smoothstep(0.025, 0.16, age)
		* (1.0 - smoothstep(0.32, 1.0, age)) * 0.42;
	ALBEDO = mix(vec3(0.56, 0.70, 0.77), vec3(0.82, 0.89, 0.93), splash);
	ALBEDO = art_color(mix(ALBEDO, vec3(0.21, 0.30, 0.35), print_alpha * 1.9));
	vec2 edge = min(UV, 1.0 - UV);
	float mesh_fade = smoothstep(0.0, 0.075, min(edge.x, edge.y));
	ALPHA = ((outer * 0.35 + inner * 0.15) * outline_fade + splash * 0.38 + print_alpha) * mesh_fade;
}
