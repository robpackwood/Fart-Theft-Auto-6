shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
render_mode shadows_disabled;
#include "res://scripts/skin_field.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"

global uniform float gas_portrait_time;
OBJECT_VALUE vec4 tone;
OBJECT_VALUE vec4 coat;
OBJECT_VALUE float stride;
OBJECT_VALUE float offset_seed;
OBJECT_VALUE int trousers;
OBJECT_VALUE int cut;
OBJECT_VALUE vec4 hair;
OBJECT_VALUE float fade_advance;
varying vec3 local;
varying vec3 cloth;
varying flat float coverage;

void vertex(){
	float dist=distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
	coverage=1.-smoothstep(82.-fade_advance,100.-fade_advance,dist);
	vec3 p=VERTEX;
	float h=p.y;
	float role=UV.x;
	local=p;
	bool arm=abs(UV.y)>1.5;
	bool shore=coat.a>.5;
	bool bare=shore || tone.w==5.;
	vec3 c=coat.rgb;
	if(role==1. || role==4.){
		c=trousers==1?vec3(.147,.235,.362):(trousers==2?vec3(.391,.248,.214):vec3(.138,.129,.238));
		if(shore) c=h<.55?tone.rgb:mix(coat.rgb,c,.54);
	}else if(role==2. || (role==6. && bare && h<1.2)){
		c=tone.rgb;
	}else if(role==3.){
		c=hair.rgb;
		if(hair.w>.5 && h<1.6){p.y-=.215;p.z+=.041;}
		if(tone.w==0. || tone.w==4. || tone.w==6.){
			if(h>1.64)c=tone.w==6.?vec3(.93,.62,.12):coat.rgb;
			if(h>1.66)p.y+=.029;
		}
	}else if(role==5.){
		c=h<.05?vec3(.78,.72,.65):tone.w<=3.?mix(coat.rgb,vec3(.16,.115,.22),.34):vec3(.091,.095,.114);
	}
	float walk=min(1.,stride);
	float sprint=max(0.,stride-1.);
	float phase=gas_portrait_time*(5.46+sprint*3.1)+offset_seed*6.2832;
	float swing=sin(phase)*sign(UV.y)*walk;
	float reach=cos(phase)*sign(UV.y)*walk;
	float lift=max(0.,reach)*(.069+.09*sprint);
	float step_length=.31+.14*sprint;
	if(arm){
		p.z-=swing*step_length*max(0.,(1.39-h)*1.25);
		p.z-=sprint*max(0.,1.1-h)*.54;
		p.y+=pow(abs(swing),2.)*max(0.,1.4-h)*.107;
	}else if(abs(UV.y)>.1){
		p.z+=swing*step_length*max(0.,.89-h)/.86;
		p.z+=lift*(1.-smoothstep(.11,.48,h));
		p.y+=lift*(1.-smoothstep(.14,.84,h));
	}
	p.y+=walk*smoothstep(.1,.8,h)*.025*pow(abs(cos(phase)),2.);
	p.z-=sprint*max(0.,h-.9)*.18;
	VERTEX=p;
	cloth=art_color(c*(.81+.19*smoothstep(.0,.62,h)));
}

void fragment(){
	if(coverage<1. && coverage<=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715)))))discard;
	vec3 c=cloth;
	float h=local.y;
	float x=abs(local.x);
	float front=smoothstep(.023,.091,-local.z);
	if(UV.x==0. || (UV.x==6. && !((cut==5 || cut==7) && h<1.18))){
		vec3 ivory=art_color(vec3(.95,.908,.815));
		vec3 ink=art_color(vec3(.08,.098,.127));
		if(cut==3 || cut==2){
			if(cut==3)c=mix(ink,c,trousers==2?.46:.27);
			else{
				vec2 lines=cos(local.xy*93.);
				float strength=1.-smoothstep(.017,.05,fwidth(h));
				c=mix(c,ink,.26+strength*.21*(lines.x+lines.y));
			}
			float gap=cut==3?clamp((h-.99)*.22,.002,.081):.048;
			c=mix(c,ivory,front*(1.-smoothstep(gap-.008,gap+.009,x)));
		}else if(cut==1){
			float v=h-x*.36-1.13;
			c*=1.-.3*smoothstep(.024,.044,v);
			c=mix(c,ivory,.66*(1.-smoothstep(.02,.04,abs(v))));
		}else if(cut==0 && UV.x==6.)c=mix(c,ivory,.9);
		else if(cut==6)c=mix(c,art_color(vec3(.90,.72,.084)),.61);
		else if(cut>=4)c*=.82;
		c*=.82+.18*smoothstep(.0,.02,x);
	}
	if(UV.x==2. && h>1.47){
		float eyes=length((vec2(x,h)-vec2(.04,1.612))*vec2(28.,62.));
		float mouth=length((vec2(x,h)-vec2(0.,1.546))*vec2(30.,95.));
		c*=1.-front*(.68*(1.-smoothstep(.33,1.,eyes))+.48*(1.-smoothstep(.23,1.,mouth)));
		c*=.72+.28*smoothstep(1.48,1.6,h);
	}
	// The distant crowd samples broad pigment only. Mipmaps filter
	// away fine skin relief before the detailed rig is retired.
	bool shore=coat.a>.5;
	if(UV.x==2. || (UV.x==6. && (shore || tone.w==5.) && h<1.2)
			|| (shore && h<.55 && (UV.x==1. || UV.x==4.))){
		c*=skin_tint(skin_field(local,offset_seed),.82);
	}
	ALBEDO=c;
	ROUGHNESS=.82;
}
