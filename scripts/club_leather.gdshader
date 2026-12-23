shader_type spatial;
render_mode cull_disabled;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D mitt:repeat_enable,filter_linear_mipmap_anisotropic;
#endif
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
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 leather=texture(mitt,uv*6.71).rgb;
	float bent=leather.r-.603;
	float worn=leather.b-.5;
	ALBEDO*=1.+.126*bent+.19*(leather.g-.67)-.097*worn;
	ROUGHNESS=clamp(ROUGHNESS+.131*bent-.233*worn,.198,.84);
#endif
}
