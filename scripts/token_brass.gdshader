shader_type spatial;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D finish_die_strike : repeat_enable,filter_linear_mipmap_anisotropic;
#endif

uniform float radius_scale = 1.0;

varying vec3 coin_position;
varying float face_direction;

void vertex() {
	coin_position = VERTEX;
	face_direction = abs(NORMAL.y);
}

void fragment() {
	vec2 face = coin_position.xz * radius_scale;
	float radius = length(face);
	float angle = atan(face.y, face.x + 0.00001);
	float concentric = sin(radius * 380.0 + sin(angle * 11.0) * 0.45);
	float tarnish = smoothstep(0.2, 0.9, sin(face.x * 31.0) * cos(face.y * 44.0));
	float border = (1.0 - smoothstep(0.007, 0.018, abs(radius - 0.302))) * face_direction;
	float bead = smoothstep(0.35, 0.92, cos(angle * 52.0)) * border;
	float groove = (1.0 - smoothstep(0.002, 0.009, abs(radius - 0.278))) * face_direction;
	float reed = smoothstep(-0.2, 0.55, cos(angle * 64.0)) * (1.0 - face_direction);
	vec3 brass = mix(vec3(0.67, 0.38, 0.13), vec3(0.32, 0.21, 0.10), tarnish * 0.55);
	ALBEDO = brass * (0.92 + 0.045 * concentric + 0.24 * bead - 0.30 * groove - 0.20 * reed);
	METALLIC = 0.73 - 0.21 * tarnish;
	ROUGHNESS = 0.34 + 0.22 * tarnish - 0.10 * bead + 0.12 * reed;
	EMISSION = brass * 0.16;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 struck=texture(finish_die_strike,face*1.39+.5).rgb;
	float print_depth=face_direction*(.12*(struck.r-.5)+.171*(struck.g-.5));
	float oxide=struck.b*(.52+.48*tarnish);
	ALBEDO*=1.+print_depth-.241*oxide;
	ROUGHNESS=clamp(ROUGHNESS+.132*oxide-.31*print_depth,.126,.833);
#endif
}
