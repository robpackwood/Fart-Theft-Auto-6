shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
global uniform vec4 gas_sun;
global uniform vec4 gas_front;
uniform sampler2D tide : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D oxide : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D casting : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 part;
varying vec3 face;
varying flat vec4 post;

void vertex(){
	part=VERTEX;
	face=NORMAL;
	post=INSTANCE_CUSTOM;
}

void fragment(){
	float night=1.-smoothstep(.014,.57,gas_sun.w);
	int slot=int(UV2.x+.5);
	vec2 plane=abs(face.y)>.644?part.xz:vec2(abs(face.x)>.585?part.z:part.x,-part.y);
	plane+=vec2(post.x,post.x*.62);
	vec3 rust=texture(oxide,plane*.726).rgb;
	vec3 salt=texture(tide,plane*.49).rgb;
	float damp=1.-smoothstep(-2.01,.28,part.y+.71*salt.g);
	float wet=max(damp,gas_front.y*.91);
	float foot=(1.-smoothstep(.0,.32,part.y))*(1.-smoothstep(.48,.95,part.x));
	float weather=smoothstep(.53,.917,rust.b);
	float chips=clamp(rust.g*1.52+smoothstep(.761,.94,rust.r)*.764,.0,.94);
	vec3 pigment=art_color(COLOR.rgb);
	float rough=.486;
	float metal=.361;
	vec3 light=vec3(0.);
	if(slot==14){
		// One warning band follows the top, sides and shoulder of the casting.
		vec3 stone=texture(casting,plane*.563).rgb;
		float run=part.z+part.y*.562+part.x*.19;
		float px=max(.001,fwidth(run));
		float stripe=1.-smoothstep(.729-px,.729+px,abs(run-.244));
		float wear=chips*.611+.048+weather*.194+foot*.27;
		vec3 paint=art_color(mix(vec3(.907,.607,.093),vec3(.103,.126,.159),stripe));
		pigment=mix(paint,pigment,clamp(wear,.0,1.))*(.768+stone*.645);
		pigment*=1.-.22*weather;
		rough=.759;
		metal=.026;
		float post_shadow=step(post.z,.1)*(1.-smoothstep(.25,.54,length(part.xz)));
		pigment*=1.-.53*post_shadow-.57*foot;
	}else if(slot==16 || slot==10){
		// A cool diffuser and nine warm, recessed optics per head.
		metal=.061;
		rough=.261;
		light=pigment*(slot==16?.109+.875*night:.516+night*3.51);
	}else if(slot==8 || slot==9){
		rough=.226;
		metal=.156;
		light=pigment*(slot==9?.611+1.933*night:.319+.591*night);
	}else if(slot==4){
		rough=.83;
		metal=.017;
		pigment*=.846+salt.r*.492;
	}else{
		vec3 oxide_color=art_color(vec3(.482,.194,.063));
		pigment=mix(pigment,oxide_color,clamp(chips+.14*weather,.0,.84));
		metal=(slot==3?.75:.381)*(1.-chips);
		rough=.367+.387*chips+.076*weather;
	}
	float algae=smoothstep(.356,.74,salt.g)*damp;
	pigment=mix(pigment,art_color(vec3(.237,.266,.153)),algae*.74);
	pigment*=.935+rust.r*.155-wet*.212;
	float halo=(1.-smoothstep(.061,.653,length(part-vec3(.041,1.291,.793))))*step(post.y,.1);
	ALBEDO=pigment;
	METALLIC=metal;
	ROUGHNESS=clamp(rough-.241*wet,.176,.856);
	EMISSION=light+pigment*night*(.042+.13*max(face.y,.0)+vec3(1.,.113,.021)*halo*1.22);
}
