uniform sampler2D street_print : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform float print_strength = 0.0;

vec3 street_shadow(vec2 world) {
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Cascaded sun shadows already reach the road and its paint.
	return vec3(1.0);
#else
	vec2 uv = world / 270.0 + 0.5;
	float core = texture(street_print, uv).r;
	float diffuse = textureLod(street_print, uv, 2.45).r;
	float cover = core * 0.80 + diffuse * 0.20;
	float cloud = smoothstep(-0.78, 0.84, sin(world.x * 0.093 + world.y * 0.17 + TIME * 0.03)
		+ 0.44 * cos(world.y * 0.22 - world.x * 0.15));
	cover += cloud * 0.19 * (1.0 - cover);
	return mix(vec3(1.0), vec3(0.42, 0.53, 0.76), print_strength * cover);
#endif
}
