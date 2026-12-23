shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D grain:repeat_enable, filter_linear_mipmap;
varying vec3 local;
void vertex(){
	COLOR.rgb=art_color(COLOR.rgb);
	local=VERTEX;
}
void fragment(){
	vec2 uv=vec2(local.x+local.z*.47, local.y+local.z*.24);
	float pores=texture(grain,uv*7.8).r-.5;
	float bend=cos(497.*local.y+239.*local.x+3.7*sin(77.*local.z));
	float creases=(1.-smoothstep(.018,.056,local.y))*bend*.076;
	ALBEDO=COLOR.rgb*(1.+pores*.26+creases);
	SPECULAR=.46;
	ROUGHNESS=.421+.24*pores+.12*creases+step(2.5,UV.x)*.27;
}
