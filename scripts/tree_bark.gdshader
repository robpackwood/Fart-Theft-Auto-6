shader_type spatial;
#include "res://scripts/tree_wind.gdshaderinc"
uniform sampler2D grain: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief: hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 stem;
varying float height;

void vertex() {
	float phase = bend_tree(VERTEX, UV2, MODEL_MATRIX, TIME);
	height = VERTEX.y;
	stem = UV + vec2(fract(phase * .74), fract(phase * .32));
}

void fragment() {
	float dry = smoothstep(.01, .58, height);
	vec3 stain = mix(vec3(.55,.56,.36),vec3(1.14,1.04,.93), dry);
	ALBEDO = texture(grain,stem).rgb * stain * COLOR.rgb * (wet ? .66 : 1.);
	NORMAL_MAP = texture(relief,stem).rgb;
	NORMAL_MAP_DEPTH = 1.04;
	ROUGHNESS = wet ? .53 : .89;
	AO = .68 + .32 * dry;
}
