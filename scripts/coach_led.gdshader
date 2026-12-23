shader_type spatial;
#include "res://scripts/bodywork.gdshaderinc"
global uniform vec4 gas_sun;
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
	float near_detail=1.-smoothstep(.003,.014,length(fwidth(p)));
	float flute=.5+.5*cos(p.x*1170.+p.y*91.);
	float ridges=mix(.87,.62+.32*cells+.24*flute,near_detail);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	float film=1.-smoothstep(.006,.126,abs(ray.y-.147));
	float top=smoothstep(.08,.79,ray.y);
	float zenith=pow(max(0.,dot(ray,gas_sun.xyz)),96.);
	float sky=.06+.94*clamp(gas_sun.w,0.,1.);
	bool signal=signal_side*chassis.x>.68;
	bool reverse_light=COLOR.b>.5;
	bool lamp=COLOR.g>.5;
	vec3 ruby=vec3(1.,.012,.025);
	vec3 white=vec3(.81,.936,1.);
	vec3 tint=imported_tail?ruby:white;
	float power=lit?1.9:.67;
	if(imported_tail){
		bool center=x<.186 && chassis.y>1.05;
		power=braking?3.55:(center?.045:(lit?1.42:.44));
	}else if(reverse_light){
		power=reversing?2.3:0.;
	}else if(lamp){
		power=lit?3.5:.034;
	}
	if(signal&&!reverse_light){ tint=vec3(1.,.245,.008);power=2.6; }
	ALBEDO=tint*(imported_tail?.43:.23)*ridges;
	EMISSION=tint*power*ridges;
	if (lamp && !imported_tail && !signal) {
		float glass=.3+.7*smoothstep(-.24,.35,ray.y);
		ALBEDO=vec3(.032,.053,.093)*glass;
		EMISSION+=vec3(.11,.19,.32)*glass*sky;
		EMISSION+=vec3(.63,.84,1.)*(.56*film+.23*top+.87*zenith)*sky;
	}
	// The clear outer lens remains reflective when the bulb is off.
	EMISSION+=vec3(.71,.81,.93)*(.12*film+.052*top+.32*zenith)*sky;
	METALLIC=.21;
	CLEARCOAT=.87;
	CLEARCOAT_ROUGHNESS=.125;
	ROUGHNESS=.146;
}
