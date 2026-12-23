shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
uniform sampler2DArray heritage:repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 side;
void vertex(){
	local=VERTEX;
	side=abs(NORMAL);
}
void fragment(){
	vec2 plane=side.y>.62?local.xz:vec2(side.x>.57?local.z:local.x,local.y);
	vec3 cast=texture(heritage,vec3(plane*2.03,.0)).rgb;
	float edge=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),2.);
	float polished=step(1.5,UV.x);
	float patina=clamp((cast.b+cast.r*.25+.39*(1.-smoothstep(.62,.809,local.y)))*(1.-polished*.667),.0,.93);
	vec3 base=art_color(COLOR.rgb)*mix(.67,1.52,cast.g);
	ALBEDO=mix(base,vec3(.037,.189,.144),patina)*(1.-.59*cast.r);
	EMISSION=ALBEDO*(.197+.147*edge)+vec3(.053,.041,.027)*polished;
	METALLIC=.553+.192*polished-.422*patina;
	ROUGHNESS=.363-.163*polished+.22*patina+.18*cast.r+.16*(cast.g-.45);
}
