shader_type spatial;
#include "res://scripts/palette.gdshaderinc"

global uniform vec4 gas_front;
global uniform vec4 gas_sun;
uniform sampler2D enamel:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D casting:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D bright:repeat_enable,filter_linear_mipmap_anisotropic;
// The mission clock stops in pause. All rigid batches share the same material.
uniform vec4 motion=vec4(.0); // time, speed, turn velocity, brake
uniform vec3 engine=vec3(.0); // left and right exhaust opening, cooling fan angle
uniform vec3 air_line=vec3(.0); // charge, horn stroke, land
varying vec3 local;
varying vec3 frame_normal;

void vertex(){
	local=VERTEX;
	frame_normal=NORMAL;
	int part=int(UV2.x+.5);
	if(part>=40){
		float side=sign(local.x);
		vec2 center=vec2(side*.437,1.681);
		float a=side*engine.z;
		mat2 spin=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		VERTEX.xz=spin*(VERTEX.xz-center)+center;
		NORMAL.xz=spin*NORMAL.xz;
	}else if(part>=20){
		// The entire rain cap including its counterweight swings about
		// the through-pin, leaving the pipe and the clevis fixed.
		float a=local.x<.0?engine.x:engine.y;
		vec2 pivot=vec2(2.363,1.688);
		mat2 rise=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)));
		VERTEX.yz=rise*(VERTEX.yz-pivot)+pivot;
		NORMAL.yz=rise*NORMAL.yz;
	}else if(part==11){
		// Fabric, eyelets and the screen-printed frequency share the mast.
		float l=clamp(-local.x*1.445,.0,1.);
		float pull=motion.y*.036;
		float a=motion.x*(6.9+abs(pull)*5.)-l*5.6+.86*local.y;
		VERTEX.z+=l*(pull+sin(a)*.072+sin(2.1*a)*.015+motion.z*.053);
		VERTEX.x+=l*(.051+pull*pull*.54+.016*cos(a));
		VERTEX.y-=l*(.11-.12*abs(pull)+.032*sin(a-.5));
		NORMAL=normalize(NORMAL+vec3(.438*l*cos(a)+pull,.067*l*cos(a),.0)*sign(NORMAL.z));
	}else if(part==13){
		float a=(clamp(air_line.x,.0,1.)-.5)*3.78;
		VERTEX.xy=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)))*(VERTEX.xy-vec2(0.,.485))+vec2(0.,.485);
	}else if(part>=14 && part<=16){
		VERTEX.y-=.083*air_line.y*(.71+.29*sin(float(part)*1.71+motion.x*31.));
	}
}

void fragment(){
	int part=int(UV2.x+.5)%20;
	vec3 face=abs(frame_normal);
	vec2 q=face.x>max(face.y,face.z)?local.zy:(face.y>face.z?local.xz:local.xy);
	vec3 surf=texture(enamel,q*.79).rgb;
	vec3 iron=texture(casting,q*1.079).rgb;
	vec3 spun=texture(bright,vec2(local.x+.53*local.y,local.z-.47*local.y)*1.82).rgb;
	vec3 color=art_color(COLOR.rgb);
	float rain=clamp(gas_front.y,.0,1.);
	float day=clamp(gas_sun.w,.0,1.);
	float night=1.-smoothstep(.0,.47,day);
	float relief=.0;
	float metal=.0;
	float rough=.56;
	float glow=.0;
	float coat=.0;
	if(part==1){
		float worn=clamp(surf.g*1.68+smoothstep(.768,.981,iron.b)*.58,.0,1.);
		color*=.86+.19*surf.r+.137*surf.b;
		color=mix(color,art_color(mix(vec3(.26,.161,.073),vec3(.69,.627,.506),iron.r)),worn);
		metal=.246+.432*worn;
		rough=.314+.181*surf.b+.216*worn;
		coat=.58-.56*worn;
		relief=.00035*surf.r-.00151*worn;
	}else if(part==2 || part==3){
		float rust=clamp(.58*iron.b+.172*surf.g,.0,.94);
		color*=.68+.474*iron.r+.19*iron.g;
		color=mix(color,art_color(vec3(.38,.193,.103)),rust);
		rough=(part==2?.629:.493)+.228*iron.r-.26*iron.g;
		metal=(part==2?.425:.811)*(1.-rust);
		relief=.00164*iron.r-.00181*iron.b+.00062*iron.g;
	}else if(part==4){
		color*=.71+.45*iron.r;
		color+=art_color(vec3(.274,.221,.172))*iron.b;
		rough=.738+.195*iron.r;
		relief=.0014*iron.r;
	}else if(part==5 || part==6){
		float c=part==5?.89:.74;
		color*=.93+.186*spun.r-.192*spun.g;
		metal=c;
		rough=.165+.155*spun.b+.154*spun.g;
		relief=.00021*spun.r;
	}else if(part==8 || part==9 || part==10){
		float flute=sin(local.y*636.)*(1.-smoothstep(.001,.006,fwidth(local.y)));
		color*=.928+.13*flute;
		relief=.00025*flute;
		rough=.194;
		glow=part==10?.57+night*2.134:part==9?.436+night*.745+motion.w*1.58:.336+night*.36;
		if(part==8 && local.y>2.1)glow+=.34+1.831*pow(max(.0,sin(motion.x*9.)),6.);
	}else if(part==12){
		rough=.11;
		metal=.631;
	}else if(part==11){
		color*=.908+.174*iron.r;
		rough=.843;
	}else{
		color*=1.-.26*surf.g;
		rough=.467+.134*surf.r;
	}
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL), v=cross(NORMAL,dx);
	float det=dot(dx,u);
	vec3 bump=(dFdx(relief)*u+dFdy(relief)*v)*sign(det)/max(abs(det),1.e-9);
	NORMAL=normalize(NORMAL-clamp(bump,vec3(-.253),vec3(.253)));
	// Broad sea horizon, pier floodlights and a restrained, warm sun glint.
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
	float water=smoothstep(-.21,.08,ray.y);
	float horizon=exp(-abs(ray.y-.063)*(18.-13.*rough));
	float spec=pow(max(.0,dot(ray,gas_sun.xyz)),mix(192.,12.,rough));
	vec3 dome=mix(vec3(.103,.109,.112),vec3(.32,.577,.796),water)*(.14+.553*day);
	dome+=vec3(1.,.863,.619)*horizon*(.235+day*.66);
	dome+=vec3(1.,.812,.524)*spec*(.166+day*2.81);
	color*=1.-rain*(.1+.118*rough);
	rough=clamp(rough*(1.-.38*rain),.115,.94);
	vec3 glint=dome*(.049*coat+.365*metal+rim*.306)*(1.-rough);
	glint*=mix(vec3(1.),color,metal*.71);
	ALBEDO=max(color,vec3(0.));
	EMISSION=glint+color*(glow+.042+.106*night);
	ROUGHNESS=rough;
	METALLIC=metal;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	CLEARCOAT=clamp(.37*coat+.22*rain,.0,1.);
	CLEARCOAT_ROUGHNESS=.263;
#endif
}
