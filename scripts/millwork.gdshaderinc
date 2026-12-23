// Physical-size finishes. The four quadrants are padded in sample space
// and bookmatched to avoid bright seams on wide slabs and cabinets.
uniform sampler2D swatches:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D faces:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D courtyard:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D prints:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D twill:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
// Seamless linear Cycles bakes. Packed data changes the finish and
// specular response together so pores do not reflect like the lacquer.
#include "res://scripts/building_layers.gdshaderinc"
#ifndef PACKED_BUILDING
uniform sampler2D walnut:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D terrazzo:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D boucle:filter_linear_mipmap_anisotropic,repeat_enable;
#endif
uniform vec2 phase=vec2(.0);
uniform vec2 extent=vec2(4.4,4.);
uniform vec3 lining:source_color=vec3(.57,.64,.69);
uniform float stone_type=1.;
vec3 stock(vec2 p,vec2 corner){
	vec2 turn=abs(fract(p*.5)*2.-1.);
	vec2 uv=(corner+.017+.966*turn)*.5;
	return textureGrad(faces,uv,dFdx(p)*.483,dFdy(p)*.483).rgb;
}
float luma_mat(vec3 t){return dot(t,vec3(.26,.65,.09));}
float balanced(vec3 value,vec3 mean){
	return clamp(luma_mat(value)/max(.01,luma_mat(art_color(mean))),.28,1.94);
}
vec3 relief_normal(vec3 n,vec3 eye_space,float h){
	vec3 dx=dFdx(eye_space);
	vec3 dy=dFdy(eye_space);
	vec3 a=cross(dy,n);
	vec3 b=cross(n,dx);
	float det=dot(dx,a);
	vec3 slope=(dFdx(h)*a+dFdy(h)*b)*sign(det)/max(.000000001,abs(det));
	return normalize(n-clamp(slope,vec3(-.23),vec3(.23)));
}
