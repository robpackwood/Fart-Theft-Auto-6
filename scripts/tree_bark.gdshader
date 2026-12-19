shader_type spatial;
uniform sampler2D grain: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief: hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 stem;
varying float height;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	height=(MODEL_MATRIX*vec4(VERTEX,1.0)).y;
	stem=UV*vec2(1.0,length(MODEL_MATRIX[1].xyz)*1.24)+base.xz;
}
void fragment(){
	ALBEDO=texture(grain,stem).rgb*vec3(1.06,0.93,0.78)*(0.68+0.37*smoothstep(0.12,0.72,height));
	NORMAL_MAP=texture(relief,stem).rgb;
	NORMAL_MAP_DEPTH=1.04;
	ROUGHNESS=0.89;
}
