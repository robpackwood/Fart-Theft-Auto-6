shader_type spatial;
#include "res://scripts/bodywork.gdshaderinc"
uniform bool imported_tail=false;
uniform bool lit=false;
uniform bool braking=false;
uniform bool reversing=false;
uniform float signal_side=0.;
varying vec3 chassis;
void vertex(){
	chassis=chassis_point(VERTEX,true);
	VERTEX=crush(VERTEX,true);
}
void fragment(){
	float x=abs(chassis.x);
	vec2 p=vec2(x,chassis.y);
	float cells=1.-smoothstep(.31,.52,length(fract(p*68.)-.5));
	float ridges=mix(.72+.37*cells,.88,smoothstep(.003,.014,length(fwidth(p))));
	bool signal=signal_side*chassis.x>.68;
	bool reverse_light=COLOR.b>.5;
	bool lamp=COLOR.g>.5;
	vec3 ruby=vec3(1.,.012,.025);
	vec3 white=vec3(.81,.936,1.);
	vec3 tint=imported_tail?ruby:white;
	float power=lit?1.9:.88;
	if(imported_tail){
		bool center=x<.186 && chassis.y>1.05;
		power=braking?3.55:(center?.045:(lit?1.42:.44));
	}else if(reverse_light){
		power=reversing?2.3:0.;
	}else if(lamp){
		power=lit?3.5:.12;
	}
	if(signal&&!reverse_light){ tint=vec3(1.,.245,.008);power=2.6; }
	ALBEDO=tint*(imported_tail?.43:.23)*ridges;
	EMISSION=tint*power*ridges;
	METALLIC=.21;
	ROUGHNESS=.146;
}
