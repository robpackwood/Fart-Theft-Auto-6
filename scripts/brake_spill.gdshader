shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled;

#include "res://scripts/palette.gdshaderinc"
global uniform vec4 gas_front;
uniform sampler2D surface_depth : hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler2D surface_colour : hint_screen_texture,filter_linear,repeat_disable;

varying flat vec4 power;
varying flat vec3 eye;
varying flat float separation;
varying flat vec2 clearance;
varying vec3 local;

void vertex(){
	vec3 right=MODEL_MATRIX[0].xyz;
	vec3 up=MODEL_MATRIX[1].xyz;
	vec3 back=MODEL_MATRIX[2].xyz;
	separation=length(right);
	clearance=vec2(length(up),length(back));
	mat3 frame=mat3(normalize(right),normalize(up),normalize(back));
	vec3 origin=MODEL_MATRIX[3].xyz;
	eye=transpose(frame)*(CAMERA_POSITION_WORLD-origin);
	power=INSTANCE_CUSTOM;
	// One truncated volume spans the rear pair. Turn signals can use
	// the same geometry facing the other way at the front of the car.
	float z=mix(-.51,2.68,.5+VERTEX.z);
	local=vec3(VERTEX.x*(3.08+1.03*max(.0,z)),VERTEX.y*(1.42+.8*max(.0,z)),z);
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(origin+frame*local,1.);
}

void fragment(){
	float raw=textureLod(surface_depth,SCREEN_UV,.0).r;
	vec4 p=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,mix(CLIP_SPACE_FAR,1.,raw),1.);
	float limit=length(p.xyz)/max(abs(p.w),.00001);
	vec3 dir=normalize(local-eye);
	vec3 hit=eye+limit*dir;
	vec3 dx=dFdx(hit),dy=dFdy(hit);
	vec3 face=normalize(cross(dx,dy)+vec3(1e-10));
	if(dot(face,dir)>.0){face=-face;}
	// Leave the asphalt and curb tops to the wet-road pass. Attenuate
	// silhouettes and grazing fragments across a depth discontinuity.
	float edge=1.-smoothstep(.079,.29,max(length(dx),length(dy)));
	float receiver=edge*(1.-smoothstep(.78,.975,abs(face.y)))*smoothstep(.023,.154,hit.z);
	vec3 base=textureLod(surface_colour,SCREEN_UV,.0).rgb;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	base*=base;
#endif
	vec3 response=.083+min(sqrt(max(vec3(.0),base)),vec3(.81))*.87;
	float haze=.024+.115*gas_front.y+.247*gas_front.z;
	vec3 light=vec3(.0);
	for(int i=0;i<2;i++){
		float stop=power[i];
		float amber=power[i+2];
		if(stop+amber<.001){continue;}
		vec3 tint=stop*vec3(1.,.026,.009)+amber*vec3(1.,.361,.025);
		float side=i==0?-1.:1.;
		vec3 source=vec3(side*(separation+.064*amber/(stop+amber)),.0,.0);
		vec3 offset=hit-source;
		float r2=max(.00001,dot(offset,offset));
		vec3 axis=offset*inversesqrt(r2);
		float gate=1.-smoothstep(clearance[i]+.18,clearance[i]+.62,hit.z);
		float outflow=smoothstep(.04,.76,axis.z)*(1.-smoothstep(.49,.925,abs(axis.y)));
		float diffuse=clamp(dot(-axis,face)*.84+.16,.0,1.);
		float falloff=(1.-smoothstep(2.68,6.65,r2))/(.403+2.36*r2);
		float strength=gate*receiver*outflow*falloff;
		vec3 half_v=normalize(-axis-dir+vec3(1e-7));
		float shine=pow(max(.0,dot(half_v,face)),19.);
		light+=tint*strength*(diffuse*response+(.148+.212*gas_front.y)*shine);
		// A short, depth-tested halo across the lens in poor visibility.
		vec3 lens=source-eye;
		float t=dot(lens,dir);
		vec3 delta=lens-dir*t;
		float visible=smoothstep(-.072,.032,limit-t)*smoothstep(.05,.57,t);
		visible*=smoothstep(.052,.76,-dir.z)*(1.-smoothstep(.057,.164,dot(delta,delta)));
		float radius=dot(delta,delta*vec3(33.,82.,48.));
		light+=tint*visible*haze*(.74*exp(-radius)+.15*exp(-.18*radius));
	}
	light*=exp(-length(eye)*(.008+.039*gas_front.z));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	light=.74*pow(light/(1.+light),vec3(.784));
#endif
	ALBEDO=light;
	ALPHA=1.;
}
