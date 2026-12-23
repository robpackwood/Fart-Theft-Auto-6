shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
uniform sampler2D tideline : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D enamel : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D deck : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D casting : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
#include "res://scripts/wharf.gdshaderinc"
uniform bool online=true;
global uniform vec4 gas_sun;
global uniform vec4 gas_front;
varying vec3 local;
varying vec3 face;
void vertex(){
	local=VERTEX;
	face=NORMAL;
}

// Paint directly on the curved shell. Ring and blades share a filtered
// edge to keep the silhouette clear at ferry distance.
vec3 warning(vec3 paint,vec2 p){
	float r=length(p);
	float px=clamp(fwidth(r),.002,.23);
	float y=p.y/max(.001,r);
	float blade=y*(3.-4.*y*y);
	float sectors=smoothstep(-px*3.,px*3.,blade)*smoothstep(.23-px,.23+px,r)*(1.-smoothstep(.78-px,.78+px,r));
	float ink=max(sectors,1.-smoothstep(.144-px,.144+px,r));
	ink=max(ink,smoothstep(.92-px,.92+px,r));
	vec3 decal=art_color(mix(vec3(1.,.765,.088),vec3(.075,.067,.057),ink));
	return mix(paint,decal,1.-smoothstep(1.-px,1.+px,r));
}

void fragment(){
	float kind=floor(UV.x+.5);
	vec3 paint=art_color(COLOR.rgb);
	vec3 n=normalize(NORMAL);
	float rim=pow(1.-clamp(dot(n,normalize(VIEW)),0.,1.),2.);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float strip=pow(1.-min(1.,abs(ray.y-.52)),19.);
	float metal=1.-step(.5,abs(kind-2.));
	float lamp=1.-step(.5,abs(kind-3.));
	ALBEDO=paint;
	ROUGHNESS=kind<.5?.32:.57-.385*metal;
	METALLIC=metal*.72;
	EMISSION=paint*(.071+lamp*1.25)+art_color(vec3(.74,.84,1.))*(strip*.18+rim*.11)*(.45+metal);
	vec2 projection=abs(face.y)>.72?local.xz:vec2(abs(face.z)>.65?local.x:local.z,-local.y);
	if(kind<2.5){
		vec3 coat=texture(enamel,projection*.713).rgb;
		vec3 brine=texture(tideline,projection*.581).rgb;
		float rust=coat.r*smoothstep(.18,.73,brine.g);
		vec3 base=mix(paint,art_color(vec3(.25,.112,.046)),rust*.73);
		ALBEDO=base*(.791+.362*coat.b+.146*coat.g)+brine.r*.048;
		ROUGHNESS=clamp(ROUGHNESS+.31*rust+.14*brine.r+.17*coat.g,.22,.88);
	}
	if(kind>10.5){
		// Project each quay wall along its dominant axis.
		vec2 wall=vec2(abs(face.z)>.63?local.x:local.z,-local.y);
		if(abs(face.y)>.7){wall=local.xz;}
		ROUGHNESS=.78;
		SPECULAR=.25;
		EMISSION=paint*.048;
		if(kind<11.5){
			vec2 slope;
			float night=1.-smoothstep(.014,.57,gas_sun.w);
			wharf_surface(local.xz,paint,gas_front.y,night,ALBEDO,ROUGHNESS,slope,EMISSION);
			NORMAL=normalize(n+mat3(VIEW_MATRIX)*vec3(slope.x,0.,slope.y));
		}else if(kind<12.5){
			vec3 salt=texture(tideline,wall*.428).rgb;
			vec3 stone=texture(casting,wall*.183).rgb;
			float band=1.-smoothstep(-2.13,-.41,local.y+.53*salt.y);
			float seam=abs(mod(wall.x+1.58,3.175)-1.58);
			float grout=1.-smoothstep(.0,.038,seam);
			ALBEDO=paint*(.52+.964*stone)*(1.-.37*grout);
			ALBEDO=mix(ALBEDO,art_color(vec3(.137,.213,.161)),salt.g*band);
			ALBEDO+=art_color(vec3(.741,.699,.513))*salt.b*.241;
			ROUGHNESS=.783-.38*band;
			EMISSION=ALBEDO*.038;
		}else if(kind<13.5){
			vec2 uv=wall*.088;
			if(length(local.xz)>1. && local.y>8. && abs(face.y)<.6){
				uv.x=abs(face.x)>.63?local.z*.078:local.x*.078;
			}
			ALBEDO=paint*mix(vec3(.58),vec3(1.29),texture(casting,uv).rgb);
		}else if(kind<14.5){
			// Use one continuous cylindrical projection per stack.
			float theta=atan(local.x-sign(local.x)*32.,local.z+12.);
			vec2 tc=vec2(theta*9./TAU,-local.y*.088);
			vec3 stone=texture(casting,tc).rgb;
			float streak=texture(grain,vec2(theta*4.1+local.x*.017,local.y*.005)).g;
			float rain=smoothstep(.47,.62,streak);
			float edge=smoothstep(73.,87.,local.y);
			float stain=rain*(.084+.24*edge+.18*gas_front.y);
			vec3 ink=warning(paint,vec2(theta*18.,local.y-47.)/9.86);
			ALBEDO=ink*(.59+.66*stone)*(1.-stain)*(1.-.26*edge);
			ROUGHNESS=.81-.33*gas_front.y;
			// Ground floodlights and a sliver of green reflected from the
			// mouth. Both are emissive falloffs, no extra dynamic lights.
			float pool=pow(.5+.5*cos(theta*8.),4.)*(1.-smoothstep(25.,73.,local.y));
			float night=1.-smoothstep(.0,.58,gas_sun.w);
			EMISSION=ALBEDO*(.052+art_color(vec3(1.,.854,.517))*pool*night*(online?.69:.074));
			if(online)EMISSION+=art_color(vec3(.475,.93,.04))*edge*edge*(.101+night*.37);
		}else if(kind<15.5){
			float flash=pow(.5+.5*sin(TIME*3.1+step(0.,local.x)*1.4),7.);
			EMISSION=paint*(.48+2.17*flash);
		}else{
			vec3 crust=texture(tideline,wall*.338).rgb;
			float band=1.-smoothstep(1.61,5.3,local.y+.84*crust.y);
			float kelp=band*(.118+.67*crust.y);
			float lichen=crust.b*band;
			float spray=crust.r*(.4+.61*band);
			vec3 salt=art_color(vec3(.916,.862,.687));
			vec3 concrete=paint*texture(casting,wall*.092).rgb*(.96+.55*smoothstep(1.,5.,local.y));
			ALBEDO=mix(concrete,art_color(vec3(.089,.174,.109)),kelp);
			ALBEDO=mix(ALBEDO,salt,min(.69,lichen*.498+spray*.34));
			ROUGHNESS=.611-.33*band+.19*lichen+.13*spray;
		}
	}
}
