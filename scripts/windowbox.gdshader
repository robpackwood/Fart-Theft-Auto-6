shader_type spatial;
render_mode cull_disabled;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D finish_terracotta : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
#include "res://scripts/palette.gdshaderinc"
global uniform float gas_portrait_time;
uniform sampler2D leaf : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool wet=false;
varying vec3 at;
varying flat float variation;
varying flat float kind;

void vertex(){
	at=VERTEX;
	kind=UV2.x;
	vec3 site=MODEL_MATRIX[3].xyz;
	variation=fract(dot(site,vec3(.413,.218,.811)));
	if(kind>=3.){
		// Use the same displacement at a joint on a stem and a petal.
		float t=gas_portrait_time>=0.?gas_portrait_time:TIME;
		float air=t*2.132+site.z+.89*site.x+at.x*2.36;
		float wave=sin(air)+.371*cos(air*2.116+t+at.z*.557);
		float tip=smoothstep(.213,.571,at.y)+.48*smoothstep(.199,.419,at.z);
		VERTEX+=vec3(.0098,.0025,.0056)*wave*tip*(wet?1.56:1.);
	}
	COLOR.rgb=art_color(COLOR.rgb);
}
void fragment(){
	float shade=clamp(UV2.y,.293,1.);
	float fall=wet?1.:0.;
	vec3 paint=COLOR.rgb;
	vec3 normal=normalize(NORMAL);
	float rough=.638;
	float gloss=.237;
	float alloy=0.;
	vec2 clay=vec2(at.x+at.z*.561,at.y-.273*at.z)*1.481+variation;
	vec2 atlas=vec2(.258+(UV.x-.5)*.123,.361-UV.y*.309);
	vec2 dx=dFdx(atlas),dy=dFdy(atlas);
	float detail=1.-smoothstep(.013,.054,max(length(dx),length(dy)));
	if(kind<2.5){
		vec3 grit=texture(grain,clay).rgb;
		float hem=smoothstep(.0,.093,at.y);
		paint*=.737+.38*grit.r-.214*grit.g+.134*hem;
		paint*=mix(vec3(.721,.839,.834),vec3(1.08,.93,.819),variation);
		if(kind>.5 && kind<1.5){
			gloss=.453;
			alloy=.647;
			rough=.394;
		}else if(kind>1.5)rough=.941;
		else rough=.695+.129*grit.g;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		if(kind<.5){
			vec3 wheel=texture(finish_terracotta,clay*1.37).rgb;
			float salt=wheel.b*hem*(1.-.77*fall);
			paint*=1.+.261*(wheel.r-.5)+.082*(wheel.g-.5);
			paint=mix(paint,art_color(vec3(.765,.61,.499)),.211*salt);
			rough=clamp(rough+.078*(wheel.g-.5)+.108*salt,.48,.96);
		}
#endif
	}else{
		if(kind>3.5 && kind<4.5){
			float rib=1.-smoothstep(.0,.057,abs(UV.x-.5));
			vec3 pixels=textureGrad(leaf,atlas,dx,dy).rgb;
			vec2 relief_xy=textureGrad(relief,atlas,dx,dy).xy-.5;
			vec3 side=normalize(cross(normal,vec3(.012,.991,.19)));
			normal=normalize(normal+(side*relief_xy.x+cross(normal,side)*relief_xy.y)*(.423*detail));
			paint*=vec3(.78,.833,.873)+pixels*.97+rib*.245*detail;
			paint*=mix(vec3(.833,.889,1.),vec3(1.176,1.083,.867),variation);
			rough=.517;
		}else if(kind>4.5){
			float center=1.-smoothstep(.06,.659,UV.y);
			float vein=sin(UV.x*36.+UV.y*2.419);
			paint*=1.063-detail*(.379*center+.051*vein);
			rough=.731;
		}
		BACKLIGHT=paint*shade*(kind<4.5?.296:.449);
	}
	ALBEDO=paint*(.312+.688*shade)*(1.-.142*fall);
	NORMAL=normal;
	AO=shade;
	SPECULAR=gloss+fall*.088;
	ROUGHNESS=rough-.169*fall;
	METALLIC=alloy;
}
