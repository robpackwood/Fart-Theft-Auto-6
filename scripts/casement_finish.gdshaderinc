#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"
#include "res://scripts/stone_finish.gdshaderinc"
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D oak_rays : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D limestone: repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D walnut: repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool wet=false;
#ifdef DISPLAY_CASE
#include "res://scripts/power_grid.gdshaderinc"
uniform bool night=false;
varying flat float supply;
#endif
varying vec3 position_m;
varying vec3 axis;
varying vec3 at;
varying flat vec2 building;
varying flat float exposure;

void vertex(){
	position_m=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(MODEL_NORMAL_MATRIX*NORMAL);
	at=VERTEX;
#ifdef DISPLAY_CASE
	supply=city_supply(MODEL_MATRIX[3].xyz);
#endif
	// Keep one family of limestone and metal finishes for an entire address.
	vec2 cell=floor(MODEL_MATRIX[3].xz/23.);
	building=fract(vec2(dot(cell,vec2(.131,.473)),dot(cell,vec2(.781,.327)))+.32);
	exposure=fract(dot(MODEL_MATRIX[3].xyz,vec3(.435,.411,.372)));
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment(){
	// The material and contact shade are attached to the casting in Blender.
	float tag=round(UV.x);
	float shade=clamp(UV.y,.23,1.);
	float collected=wet?clamp(.48+axis.y*.39+.08*exposure,.0,1.):0.;
	vec2 p=axis.y>.61?position_m.xz:vec2(axis.x>.63?position_m.z:position_m.x,-position_m.y);
	vec2 dx=dFdx(p);
	vec2 dy=dFdy(p);
	float pixel=max(length(dx),length(dy));
	float visible=1.-smoothstep(.009,.041,pixel);
	float age=.39+.31*building.x+.14*exposure;
	vec3 tone=COLOR.rgb;
	float rough=.682;
	float relief=.0;
	float alloy=.0;
#ifdef DISPLAY_CASE
	float drip=1.-smoothstep(.146,.537,at.y);
	vec3 lit=vec3(.0);
#else
	float drip=smoothstep(.33,.683,-at.y);
#endif
	if(tag<.5){
		tone*=mix(vec3(.852,.909,.966),vec3(1.036,.95,.889),building.y);
		vec3 grain=textureGrad(limestone,p+building,dx,dy).rgb;
		tone*=.883+.251*grain.r-.214*grain.g-.081*drip;
		relief=(grain.r-.484*grain.g)*.0016;
		tone=stone_finish(tone,p,dx,dy,building,age,.89,.32+.494*drip,collected,.91,relief,rough);
	}else if(tag<3.5){
		alloy=tag>2.5?.723:(tag>1.5?.58:.269);
		rough=tag>2.5?.321:.399;
		float patina=building.y*.6+.4*exposure;
		if(tag>2.5){
			tone=mix(tone,art_color(vec3(.21,.342,.31)),.33*patina*shade);
		}else if(tag>1.5){
			tone*=mix(vec3(.793,.928,.989),vec3(1.041,.942,.817),patina);
		}else{
			tone*=mix(vec3(.702,.869,.96),vec3(1.194,1.03,.882),building.x);
		}
		if(visible>.0)tone=metal_finish(tone,p+building,.27+age*.52+drip*.15,alloy,visible,rough);
	}else if(tag<4.5){
		vec3 timber=textureGrad(walnut,p*vec2(1.336,.676)+building,dx*vec2(1.336,.676),dy*vec2(1.336,.676)).rgb;
		tone*=.827+.437*timber.r-.112*timber.b;
		tone*=mix(vec3(.833,.986,1.085),vec3(1.183,.953,.762),building.x);
		rough=.46+timber.g*.21;
		relief=.00066*(timber.r-timber.g);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec2 grain_scale=vec2(1.81,.79);
		vec3 rays=textureGrad(oak_rays,p.yx*grain_scale.yx+building,dx.yx*grain_scale.yx,dy.yx*grain_scale.yx).rgb;
		tone*=1.+visible*(.173*(rays.b-.5)+.294*rays.r);
		rough+=.148*(rays.g-.5);
		relief+=.00024*(rays.b-rays.r);
#endif
#ifdef DISPLAY_CASE
	}else if(tag>7.5){
		vec3 glaze=textureGrad(limestone,p*3.1+building,dx*3.1,dy*3.1).rgb;
		rough=.284+.089*glaze.g;
		relief=.00038*glaze.r;
		tone*=.909+.239*glaze.r-.129*glaze.g;
	}else if(tag>6.5){
		// Fluted milk glass in a metal socket. Suppress fine grooves at a distance.
		float rib=.5+.5*cos(659.*at.x);
		float groove=1.-smoothstep(.0011,.0052,pixel);
		float bright=pow(clamp(dot(NORMAL,VIEW),.0,1.),.46);
		tone*=.66+.19*bright+groove*.14*rib;
		lit=tone*supply*(night?1.79:.136)*(.61+.39*bright);
		rough=.321+.14*groove*rib;
#endif
	}else{
		rough=.853;
	}
#ifdef DISPLAY_CASE
	if(night && tag<6.5){
		vec3 offset=at-vec3(sign(at.x)*.689,1.487,.407);
		float spill=.013/(.014+dot(offset,offset));
		lit=tone*vec3(1.,.694,.419)*supply*spill*.53*shade;
	}
	EMISSION=lit;
	tone*=1.-drip*.123;
#endif
	ALBEDO=tone*mix(.47+shade*.53,shade,visible)*(.997-.178*collected);
	ROUGHNESS=clamp(rough-.207*collected,.176,.914);
	METALLIC=alloy;
	AO=shade;
	SPECULAR=.367+.164*alloy;
	vec3 x=dFdx(VERTEX), y=dFdy(VERTEX);
	vec3 a=cross(y,NORMAL), b=cross(NORMAL,x);
	float det=dot(a,x);
	vec3 d=sign(det)*(a*dFdx(relief)+b*dFdy(relief))/max(.0000001,abs(det));
	NORMAL=normalize(NORMAL-visible*d);
}
