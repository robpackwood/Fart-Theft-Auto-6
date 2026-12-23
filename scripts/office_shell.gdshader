shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/stone_finish.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"
global uniform float gas_portrait_time;
global uniform vec3 gas_horizon;
global uniform vec3 gas_sky;
global uniform vec4 gas_sun;
uniform bool night=false;
uniform sampler2D limestone: repeat_enable,filter_linear_mipmap_anisotropic;
#include "res://scripts/roof_felt.gdshaderinc"
uniform bool wet=false;
varying vec3 world;
varying vec3 orient;
varying flat float kind;
varying flat vec2 site;
varying float shade;

void vertex(){
	kind=UV.x;
	shade=UV.y;
	vec3 base=MODEL_MATRIX[3].xyz;
	site=floor(base.xz/23.);
	if(kind>5.5 && kind<6.5){
		// The blade roots and tips share one pivot in the condenser housing.
		float t=gas_portrait_time>=0.?gas_portrait_time:TIME;
		float turn=t*(UV2.x<.0?6.13:-7.22)*step(.5,city_supply(base));
		mat2 rot=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)));
		VERTEX.xz=UV2+rot*(VERTEX.xz-UV2);
		NORMAL.xz=rot*NORMAL.xz;
	}
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	orient=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment(){
	vec3 axis=abs(orient);
	vec2 at=axis.y>.61?world.xz:vec2(axis.x>.63?world.z:world.x,-world.y);
	vec2 dx=dFdx(at),dy=dFdy(at);
	float pixel=max(length(dx),length(dy));
	float detail=1.-smoothstep(.013,.051,pixel);
	float age=.37+.338*fract(dot(site,vec2(.436,.857)));
	float damp=wet?.66+.26*max(.0,orient.y):.0;
	float occlusion=clamp(shade,.22,1.);
	vec3 paint=COLOR.rgb;
	float rough=.677;
	float relief=.0;
	float alloy=.0;
	if(kind<.5){
		vec3 chalk=textureGrad(limestone,at+site*.173,dx,dy).rgb;
		paint*=.837+.288*chalk.r-.252*chalk.g;
		relief=(chalk.r-.491*chalk.g)*.0027;
		paint=stone_finish(paint,at,dx,dy,site,age,.804,.684,damp,.86,relief,rough);
	}else if(kind>7.5){
		vec3 coat=mix(vec3(.449,.502,.443),vec3(.514,.419,.343),smoothstep(.43,.67,age));
		paint=art_color(mix(coat,vec3(.401,.421,.473),smoothstep(.588,.694,age)));
		vec3 leach=textureGrad(runoff_map,at*vec2(1.73,.74),dx*1.7,dy*1.7).rgb;
		paint=mix(paint,art_color(vec3(.453,.215,.123)),leach.r*.295);
		rough=.412+.137*leach.g;
		alloy=.28;
		if(detail>.0)paint=metal_finish(paint,at,age+.21,alloy,detail,rough);
	}else if(kind>6.5){
		// Translucent wired roof glass is lit by the open sky. Clouds and
		// warm factory lighting are diffused by the ribbed casting.
		float view_angle=clamp(dot(VIEW,NORMAL),.0,1.);
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		vec3 outer=mix(gas_horizon,gas_sky,smoothstep(-.26,.74,ray.y));
		float light=max(.0,dot(gas_sun.xyz,ray));
		outer+=vec3(1.,.826,.689)*gas_sun.w*.391*pow(light,16.);
		float flutes=detail*cos(at.x*176.47)*.046;
		vec3 pressed=textureGrad(rolled_steel,at*1.53,dx*1.53,dy*1.53).rgb;
		float current=city_supply(world);
		float tint=.81+flutes+.18*pressed.g-.098*pressed.b;
		vec3 glow=night?vec3(.61,.384,.203)*current:vec3(.076,.108,.133);
		paint*=tint;
		EMISSION=mix(glow,outer,.217+.383*pow(1.-view_angle,3.))*tint;
		relief=.00137*flutes;
		rough=.393;
		alloy=.13;
	}else if(kind<3.5 || kind>5.5){
		alloy=kind<1.5?.344:kind<2.5?.532:.698;
		rough=kind<1.5?.429:kind<2.5?.386:.329;
		if(detail>.0)paint=metal_finish(paint,at,age,alloy,detail,rough);
		if(kind>2.5&&kind<3.5){
			// Oxidation collects near the seams under metal flashings.
			vec3 rain=textureGrad(runoff_map,at*vec2(.364,.161),dx*.37,dy*.37).rgb;
			float patch=age*(.77*rain.r+.53*(1.-occlusion));
			paint=mix(paint,art_color(vec3(.218,.339,.311)),clamp(patch,.0,.531));
			rough+=patch*.148;
		}
	}else if(kind<4.5){
		float water=.0;
		paint=mineral_roof(paint,at,dx,dy,1.-axis.y,damp,relief,rough,water);
	}else rough=.915;
	ALBEDO=paint*(.34+.66*occlusion)*(1.-.19*damp);
	AO=occlusion;
	ROUGHNESS=clamp(rough-damp*.226,.174,.949);
	SPECULAR=.326+alloy*.188;
	METALLIC=alloy;
	vec3 x=dFdx(VERTEX),y=dFdy(VERTEX);
	vec3 a=cross(y,NORMAL),b=cross(NORMAL,x);
	float det=dot(a,x);
	vec3 gradient=sign(det)*(a*dFdx(relief)+b*dFdy(relief))/max(.0000001,abs(det));
	NORMAL=normalize(NORMAL-detail*gradient);
}
