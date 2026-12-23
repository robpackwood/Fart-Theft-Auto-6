shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/stone_finish.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D firing : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D clay : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D limestone : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool wet;
uniform bool night;
varying vec3 p;
varying vec3 axis;
varying flat float coat;
varying flat float supply;
varying flat vec2 sample_origin;
varying float shade;

void vertex(){
	p=VERTEX;
	axis=NORMAL;
	coat=UV.x;
	shade=UV.y;
	supply=city_supply(MODEL_MATRIX[3].xyz);
	vec2 cell=floor(MODEL_MATRIX[3].xz/23.);
	sample_origin=fract(vec2(dot(cell,vec2(.321,.728)),dot(cell,vec2(.403,.537)))+.371);
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment(){
	vec3 n=abs(axis);
	vec2 plane=n.y>max(n.x,n.z)?p.xz:vec2(n.x>n.z?p.z:p.x,p.y);
	vec3 ds=dFdx(p),dt=dFdy(p);
	vec2 dx=dFdx(plane),dy=dFdy(plane);
	float detail=1.-smoothstep(.009,.041,max(length(ds),length(dt)));
	float drip=1.-smoothstep(.181,.552,p.y);
	float water=wet?.51+.49*max(.0,axis.y):.0;
	vec3 paint=COLOR.rgb;
	vec3 glow=vec3(.0);
	float rough=.689;
	float relief=.0;
	float metal=.0;
	if(coat>6.5 && coat<7.5){
		// Wrap twelve tiles around the column. Differentiate the arc
		// directly so the joint at atan's branch cut has the same mip.
		float angle=atan(p.z,p.x);
		vec2 dir=vec2(-p.z,p.x)/(3.14159265*max(.009,dot(p.xz,p.xz)));
		vec4 tile=textureGrad(clay,vec2(angle/3.14159265+.061,(p.y-.14)/1.8),
			vec2(dot(dir,ds.xz),ds.y/1.8),vec2(dot(dir,dt.xz),dt.y/1.8));
		paint=mix(art_color(vec3(.464,.421,.389)),paint,tile.a)*(.661+tile.g*.62);
		rough=tile.b+.056;
		relief=.0056*(tile.r-.681);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 glaze=textureGrad(firing,vec2(angle/3.14159265,p.y),
			vec2(dot(dir,ds.xz),ds.y),vec2(dot(dir,dt.xz),dt.y)).rgb;
		paint*=1.+.107*(glaze.b-.5)-.168*glaze.r-.093*glaze.g;
		rough+=.076*(glaze.b-.5)+.19*glaze.r;
		relief+=.00027*(glaze.b-glaze.r);
#endif
	}else if(coat<.5 || coat>7.5){
		vec3 stone=textureGrad(limestone,plane+sample_origin,dx,dy).rgb;
		paint*=.853+.28*stone.r-.24*stone.g;
		relief=.00158*(stone.r-.673*stone.g);
		paint=stone_finish(paint,plane,dx,dy,sample_origin,.48+.37*sample_origin.x,.61,
			.38+.41*drip,water,.91,relief,rough);
	}else if(coat<2.5){
		metal=coat<1.5?.24:.718;
		rough=.503-.23*metal;
		if(detail>.0)paint=metal_finish(paint,plane+sample_origin,.332+.244*drip,metal,detail,rough);
	}else if(coat<4.5){
		rough=.255;
		float center=clamp(dot(NORMAL,VIEW),.0,1.);
		float lamp=coat<3.5?1.76:1.38;
		glow=paint*(night?lamp:.217)*supply*(.397+.603*center);
	}
	if(night && coat<2.5){
		float spill=exp(-16.*abs(p.y-2.49))*smoothstep(1.87,2.11,abs(p.x));
		float band=exp(-15.*abs(p.y-2.03))+exp(-17.*abs(p.y-2.937));
		glow=paint*vec3(.354,.53,.683)*supply*(.43*band+.71*spill);
	}
	ALBEDO=paint*(.593+.407*shade)*(1.-.139*drip-.162*water);
	ROUGHNESS=clamp(rough-.153*water,.122,.916);
	METALLIC=metal;
	AO=shade;
	EMISSION=glow;
	vec3 x=dFdx(VERTEX),y=dFdy(VERTEX);
	vec3 a=cross(y,NORMAL),b=cross(NORMAL,x);
	float det=dot(x,a);
	NORMAL=normalize(NORMAL-detail*sign(det)*(a*dFdx(relief)+b*dFdy(relief))/max(1.e-8,abs(det)));
}
