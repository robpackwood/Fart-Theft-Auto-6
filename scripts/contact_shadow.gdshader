shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

void fragment() {
	float radius = length((UV - vec2(0.5)) * 2.0);
	ALBEDO = vec3(0.055, 0.047, 0.041);
	ALPHA = (1.0 - smoothstep(0.19, 1.0, radius)) * 0.42;
}
