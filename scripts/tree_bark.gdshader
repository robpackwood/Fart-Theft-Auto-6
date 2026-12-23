shader_type spatial;
#include "res://scripts/tree_wind.gdshaderinc"
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D cork : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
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
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 bark=texture(cork,stem*vec2(1.87,2.91)).rgb-vec3(.435,.504,.134);
	ALBEDO*=1.+.39*bark.g-.262*bark.r+vec3(.11,.24,.055)*bark.b*(1.-dry*.68);
	NORMAL_MAP.xy+=vec2(bark.g,-bark.r)*.091;
#endif
	NORMAL_MAP_DEPTH = 1.04;
	ROUGHNESS = wet ? .53 : .89;
	AO = .68 + .32 * dry;
}
