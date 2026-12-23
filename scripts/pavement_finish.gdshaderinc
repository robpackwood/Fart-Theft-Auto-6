// The same physical crack and high stones continue across lane paint,
// the centre of a junction and the extra asphalt beneath parked cars.
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D tar_chips : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D repair_coat : filter_linear_mipmap_anisotropic,repeat_enable;
#endif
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
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// The sealer follows the traffic direction. Fade between the roads in
	// a junction before switching axes so a diagonal seam cannot appear.
	vec2 lane=abs(mod(point+11.5,23.)-11.5);
	bool ns=lane.x<lane.y;
	vec2 course=ns?point:point.yx;
	vec2 scale=vec2(.234,.138);
	vec3 sealant=textureGrad(repair_coat,course*scale,(ns?dx:dx.yx)*scale,
		(ns?dy:dy.yx)*scale).rgb-vec3(.5,.36,.506);
	float run=smoothstep(.21,2.82,abs(lane.x-lane.y));
	fault.b+=run*(.63*sealant.g-.42*sealant.r+.31*sealant.b);
	fault.rg*=1.-run*.72*sealant.g;
#endif
	return vec3(fault.rg*cracked*fade,mix(.5,.61*fault.b+.39*secondary.b,fade));
}
vec3 pavement_grain(vec2 point,vec2 dx,vec2 dy){
	float fade=1.-smoothstep(.004,.028,max(length(dx),length(dy)));
	if(fade<.001)return vec3(.0);
	vec3 field=textureGrad(macadam,point*1.32,dx*1.32,dy*1.32).rgb;
	vec3 bed=field-vec3(.426,.063,.487);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Sample the same chips on the road, on a parking apron and through
	// the holes in the yellow lines. All three use the street plane.
	vec3 stone=textureGrad(tar_chips,point*1.84,dx*1.84,dy*1.84).rgb-vec3(.576,.177,.291);
	bed.r+=.58*stone.x-.41*stone.z;
	bed.g+=.43*stone.y;
	bed.b+=.45*stone.x-.24*stone.y;
#endif
	return bed*fade;
}
#include "res://scripts/planar_slope.gdshaderinc"
