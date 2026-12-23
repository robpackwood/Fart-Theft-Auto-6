shader_type spatial;
#include "res://scripts/roof_felt.gdshaderinc"
uniform vec4 color:source_color;
uniform bool wet=false;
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
	ALBEDO=mix(color.rgb,roofing,upper)*(1.-damp*.142);
	AO=1.-upper*edge*.33;
	ROUGHNESS=mix(.681-.228*damp,roof_rough,upper);
	SPECULAR=.337+.166*water;
	vec3 x=dFdx(VERTEX),y=dFdy(VERTEX);
	vec3 a=cross(y,NORMAL),b=cross(NORMAL,x);
	float det=dot(a,x);
	vec3 slope=sign(det)*(a*dFdx(relief)+b*dFdy(relief))/max(.0000001,abs(det));
	NORMAL=normalize(NORMAL-upper*slope);
}
