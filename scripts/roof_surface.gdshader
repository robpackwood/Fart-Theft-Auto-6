shader_type spatial;
#include "res://scripts/roof_felt.gdshaderinc"
uniform vec4 color:source_color;
uniform bool wet=false;
uniform sampler2DArray equipment : repeat_disable, filter_linear_mipmap_anisotropic;
uniform int deck_kind=-1;
varying vec3 world_pos;
varying vec3 world_normal;
varying vec2 roof_uv;
varying flat vec2 origin;

void vertex() {
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	roof_uv=VERTEX.xz+vec2(.5);
	origin=MODEL_MATRIX[3].xz;
}

void fragment(){
	float edge_m=min(min(roof_uv.x,1.-roof_uv.x),min(roof_uv.y,1.-roof_uv.y))*9.6;
	float edge=1.-smoothstep(.281,.541,edge_m);
	float upper=smoothstep(.671,.942,world_normal.y);
	float damp=wet?1.:0.;
	float roof_rough=.0;
	float relief=.0;
	float water=.0;
	// Keep the painted fascia from the building. Use a mineral roll on top.
	vec2 p=world_pos.xz-origin;
	if(fract(dot(origin,vec2(.327,.174)))>.5)p=p.yx;
	p+=fract(origin*vec2(.309,.216))*4.32;
	vec3 neutral=mix(vec3(.104,.098,.09),vec3(.089,.107,.122),fract(dot(origin,vec2(.134,.087))));
	vec3 paint=mix(neutral,color.rgb,.218);
	vec3 roofing=mineral_roof(paint,p,dFdx(p),dFdy(p),edge,damp,relief,roof_rough,water);
	// Contact and dripping follow the roof fittings in physical space.
	// The roll of roofing itself can still rotate from lot to lot.
	float shelter=.0;
	if(deck_kind>=0){
		vec4 marks=texture(equipment,vec3(roof_uv,float(deck_kind)));
		shelter=marks.r;
		float years=.43+.57*fract(dot(origin,vec2(.144,.193)));
		float tint=marks.b*years*(.28+.35*marks.g);
		float pool=marks.a*damp;
		roofing=mix(roofing,roofing*vec3(1.58,.657,.385),tint);
		roofing*=1.-.42*shelter-.246*years*marks.g-.13*pool;
		water=max(water,pool);
		roof_rough=mix(roof_rough,.21,.84*pool);
		relief*=1.-.74*pool;
	}
	ALBEDO=mix(color.rgb,roofing,upper)*(1.-damp*.142);
	AO=(1.-upper*edge*.33)*(1.-upper*shelter*.831);
	ROUGHNESS=mix(.681-.228*damp,roof_rough,upper);
	SPECULAR=.337+.166*water;
	vec3 x=dFdx(VERTEX),y=dFdy(VERTEX);
	vec3 a=cross(y,NORMAL),b=cross(NORMAL,x);
	float det=dot(a,x);
	vec3 slope=sign(det)*(a*dFdx(relief)+b*dFdy(relief))/max(.0000001,abs(det));
	NORMAL=normalize(NORMAL-upper*slope);
}
