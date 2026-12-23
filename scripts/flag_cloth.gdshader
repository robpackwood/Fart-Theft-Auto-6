shader_type spatial;
render_mode cull_disabled;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D ripstop:repeat_enable,filter_linear_mipmap_anisotropic;
#endif

uniform sampler2D print_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float streaming = 0.0;
uniform float edge = 0.0;
uniform float glow = 0.64;

void vertex() {
	float seed = MODEL_MATRIX[3].x + MODEL_MATRIX[3].z;
	float phase = TIME * 4.8 + seed * .49;
	float spread = abs(UV.x-edge);
	float scale = streaming * spread * spread;
	float curve = phase - UV.x * 6.3 + UV.y * 9.0;
	float wave = .075 * sin(curve) + .022 * sin(curve * 2.2 - phase * .6);
	VERTEX.z += scale * wave;
	VERTEX.x -= scale * (1.0 - 2.0 * edge) * (.02 + .019 * sin(curve));
	NORMAL = normalize(vec3(.55*scale*cos(curve),.18*scale*cos(curve),1.0));
}

void fragment() {
	vec3 dye = texture(print_map, UV).rgb;
	vec2 pitch = UV * vec2(261.,1180.);
	vec2 detail = 1.0 - smoothstep(vec2(.05),vec2(.6),fwidth(pitch));
	float weave = dot(cos(pitch * TAU), detail);
	float fold = 1.0 - streaming * (.06 * sin(UV.y * 80. + UV.x * 4.) + .032 * sin(UV.y * 177.));
	ALBEDO = dye * (.86 + weave * .042) * fold;
	EMISSION = dye * glow * fold;
	ROUGHNESS = .66;
	SPECULAR = .29;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Square reinforcement threads travel with the flexing panel.
	vec3 yarn=texture(ripstop,UV*vec2(3.,11.)).rgb;
	float rib=yarn.r-.227;
	float fold_tone=.117*(yarn.g-.536)+.158*fold*(yarn.b-.5);
	ALBEDO*=1.+fold_tone+.119*rib;
	EMISSION*=1.+.61*fold_tone-.094*rib;
	ROUGHNESS+=.114*rib;
#endif
}
