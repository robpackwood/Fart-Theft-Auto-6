// The same physical crack and high stones continue across lane paint,
// the centre of a junction and the extra asphalt beneath parked cars.
uniform sampler2D macadam : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fissures : filter_linear_mipmap_anisotropic,repeat_enable;

vec3 pavement_stress(vec2 point,vec2 dx,vec2 dy){
	float pixel=max(length(dx),length(dy));
	float fade=1.-smoothstep(.033,.142,pixel);
	if(fade<.001)return vec3(.0,.0,.5);
	vec2 p=point*.173;
	vec3 fault=textureGrad(fissures,p,dx*.173,dy*.173).rgb;
	vec3 secondary=textureGrad(fissures,-p.yx*.413+.371,-dx.yx*.07145,-dy.yx*.07145).rgb;
	float cracked=smoothstep(.478,.726,secondary.b);
	return vec3(fault.rg*cracked*fade,mix(.5,.61*fault.b+.39*secondary.b,fade));
}
vec3 pavement_grain(vec2 point,vec2 dx,vec2 dy){
	float fade=1.-smoothstep(.004,.028,max(length(dx),length(dy)));
	if(fade<.001)return vec3(.0);
	vec3 field=textureGrad(macadam,point*1.32,dx*1.32,dy*1.32).rgb;
	return (field-vec3(.426,.063,.487))*fade;
}
#include "res://scripts/planar_slope.gdshaderinc"
