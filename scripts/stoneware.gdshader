shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/stone_finish.gdshaderinc"

uniform sampler2D clay : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool wet;
uniform bool terra_cotta;
global uniform vec4 gas_sun;
varying vec3 work;
varying vec3 normal_world;
varying flat vec2 block;
varying flat float supply;

void vertex(){
	work=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	block=floor(MODEL_MATRIX[3].xz/23.);
	supply=city_supply(MODEL_MATRIX[3].xyz);
}

// Each 1.80 m of wall uses six hand-pressed tiles per course. Shared
// coordinates keep joints continuous across all the infill around a window.
void fragment(){
	vec2 bay=work.xz-(block+.5)*23.;
	bool side=abs(normal_world.x)>.5;
	float u=side?-sign(normal_world.x)*bay.y:sign(normal_world.z)*bay.x;
	vec2 p=abs(normal_world.y)>.5?bay:vec2(u,work.y-.14);
	vec2 dx=dFdx(p),dy=dFdy(p);
	float pixel=max(length(dx),length(dy));
	float detail=1.-smoothstep(.004,.026,pixel);
	float visible=1.-smoothstep(.047,.163,pixel);
	vec2 seed=fract(vec2(dot(block,vec2(.177,.27)),dot(block,vec2(.37,.159)))+.32);
	vec2 tex=(p+vec2(.15,.0))/1.8+floor(seed*6.)*vec2(1./6.,1./6.);
	vec3 eye=CAMERA_POSITION_WORLD-work;
	vec2 facing=vec2(side?-sign(normal_world.x)*eye.z:sign(normal_world.z)*eye.x,eye.y);
	vec2 slope=facing/max(.002,max(length(eye)*.39,abs(dot(eye,normal_world))));
	vec2 gx=dx/1.8,gy=dy/1.8;
	vec4 fired=textureGrad(clay,tex,gx,gy);
	if(detail>.01){
		vec2 parallax=slope*.006/1.8*detail;
		tex+=parallax*(fired.r-.734);
		fired=textureGrad(clay,tex,gx,gy);
	}
	float relief=(fired.r-.68)*.006;
	float glaze=fired.a;
	float grout=1.-glaze;
	float rough=fired.b;
	float coverage=clamp(pixel,.001,.036);
	float low=1.-smoothstep(.30-coverage,.30+coverage,p.y);
	float band=1.-smoothstep(.075-coverage,.075+coverage,abs(p.y-1.725));
	vec3 field=art_color(terra_cotta?vec3(.78,.641,.516):vec3(.843,.831,.779));
	vec3 trim=art_color(terra_cotta?vec3(.414,.247,.252):vec3(.211,.315,.396));
	vec3 tint=mix(field,trim,low);
	// The warm chain has an inlaid band above the windows. The cooler
	// chain uses a fine double line in the glaze near the cornice.
	float cream=terra_cotta?band:0.;
	if(terra_cotta){
		vec2 q=abs(vec2(fract(p.x/.30)-.5,(p.y-1.725)/.15));
		float kite=1.-smoothstep(.264,.30+coverage/.15,q.x*1.21+q.y);
		tint=mix(tint,mix(field*1.23,trim,kite*visible),cream);
	}else{
		float stripe=1.-smoothstep(.006,.009+coverage,abs(abs(p.y-2.638)-.023));
		tint=mix(tint,trim,stripe*detail);
	}
	tint*=1.+(fired.g-.539)*vec3(.706,.84,.96);
	vec3 lime=art_color(vec3(.499,.473,.419))*(.664+.612*fired.g);
	tint=mix(lime,tint,glaze);
	float splash=1.-smoothstep(.14,.69,work.y);
	float eaves=1.-smoothstep(.023,.63,abs(work.y-2.019));
	float rain=wet?clamp(.4+.49*splash+.16*grout,.0,1.):.0;
	tint=stone_finish(tint,p,dx,dy,block,.39+.42*seed.y,.172+.76*grout,
		.28+.42*splash+.17*eaves,rain,.32,relief,rough);
	float edge=min(abs(abs(u)-2.95)-1.062,abs(u)-.789);
	float recess=(1.-smoothstep(.0,.14,edge))*(1.-smoothstep(.82,.942,abs(work.y-1.041)));
	float shadow=.22*recess+.18*eaves+.137*splash;
	ALBEDO=tint*(1.-shadow-.186*rain-.159*grout);
	AO=clamp(1.-shadow-.24*grout,.0,1.);
	ROUGHNESS=clamp(rough+.041+.106*float(terra_cotta)-rain*.168,.146,.911);
	SPECULAR=.361+.089*glaze;
	vec3 x=dFdx(VERTEX),y=dFdy(VERTEX);
	vec3 a=cross(y,NORMAL),b=cross(NORMAL,x);
	float determinant=dot(x,a);
	vec3 gradient=(a*dFdx(relief)+b*dFdy(relief))*sign(determinant)/max(1.e-8,abs(determinant));
	NORMAL=normalize(NORMAL-gradient*visible);
	if(gas_sun.w<.03){
		float strip=exp(-abs(work.y-2.49)*6.)*smoothstep(1.67,2.28,abs(u));
		float lamps=exp(-6.*length(vec2(abs(u)-.786,work.y-1.497)));
		vec3 hue=terra_cotta?vec3(.586,.265,.472):vec3(.138,.432,.574);
		EMISSION=ALBEDO*(hue*(.27+strip*.78)+vec3(.826,.478,.217)*lamps*.57)*supply;
	}
}
