shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled;
#include "res://scripts/palette.gdshaderinc"

global uniform vec4 gas_sun;
uniform sampler3D pulse : filter_linear,repeat_disable;
uniform sampler2D street_depth : hint_depth_texture,filter_nearest,repeat_disable;
uniform vec4 bounds[24];
uniform vec2 draft;
uniform sampler2D eddies : filter_linear_mipmap, repeat_enable;
uniform float clock;
varying flat vec3 eye;
varying vec3 local;
varying flat vec4 time_pair;
varying flat vec4 tint;

void vertex(){
	float age=max(.0,clock-INSTANCE_CUSTOM.r);
	float drive=INSTANCE_CUSTOM.g;
	float speed=INSTANCE_CUSTOM.b;
	float energy=abs(INSTANCE_CUSTOM.a);
	float seed=fract((float(INSTANCE_ID)+.55)*.61803398);
	float seconds=age*(1.+seed*.147);
	float frame=clamp(seconds*30.-1.,.0,23.);
	int i=min(22,int(frame));
	vec4 sample_box=mix(bounds[i],bounds[i+1],frame-float(i));
	float growth=1.+seconds*(1.841+.68*drive+.644*seed);
	float length_m=sample_box.w*growth;
	time_pair=vec4(float(i),frame-float(i),length_m,seconds);
	mat3 axes=mat3(MODEL_MATRIX);
	vec3 nozzle=MODEL_MATRIX[3].xyz;
	// Retain forward momentum at the mouth and entrain local air as
	// the pulse slows down. New and old emissions follow separate paths.
	vec3 centre=sample_box.xyz;
	float carry=.099*(1.-exp(-10.1*age));
	float jet=(.691+1.02*drive)*.395*(1.-exp(-2.54*age));
	centre.z+=jet-speed*carry;
	centre.x+=(seed-.5)*.24*age;
	centre.y+=age*age*(.26+.13*seed);
	centre=axes*centre+nozzle;
	centre.xz+=draft*(age-.173*(1.-exp(-5.78*age)));
	eye=transpose(axes)*(CAMERA_POSITION_WORLD-centre)/length_m;
	local=VERTEX;
	float distance_m=distance(CAMERA_POSITION_WORLD,centre);
	float fade=smoothstep(.07,.45,distance_m)*(1.-smoothstep(15.,26.,distance_m));
	float weight=energy*fade*smoothstep(.0,.054,age)*(1.-smoothstep(.157,.773,seconds));
	vec3 sky=mix(vec3(.622,.669,.768),vec3(.86,.876,.882),gas_sun.w);
	if(INSTANCE_CUSTOM.a<.0)sky+=vec3(.135,-.023,-.043)*exp(-seconds*4.31)*(1.-.73*gas_sun.w);
	tint=vec4(art_color(sky),weight);
	vec3 world=centre+axes*local*length_m;
	POSITION=weight>.0001 ? PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.) : vec4(2.,2.,2.,1.);
}

float density(vec3 p,float index){
	// Each frame occupies forty slices. The first and last are empty,
	// and half-texel padding keeps samples in the current frame.
	vec3 q=clamp(p+vec3(.5),vec3(.0125),vec3(.9875));
	q.z=(q.z+index)/24.;
	float a=textureLod(pulse,q,0.).r;
	q.z+=1./24.;
	float b=textureLod(pulse,q,0.).r;
	return mix(a*a,b*b,time_pair.y);
}

void fragment(){
	float depth=textureLod(street_depth,SCREEN_UV,0.).r;
	vec4 at_clip=vec4(SCREEN_UV*2.-1.,mix(CLIP_SPACE_FAR,1.,depth),1.);
	vec4 wall=INV_PROJECTION_MATRIX*at_clip;
	float stop=length(wall.xyz)/max(.00001,abs(wall.w))/time_pair.z;
	vec3 dir=normalize(local-eye);
	vec3 inv=sign(dir)/max(abs(dir),vec3(.000001));
	vec3 entry=-eye*inv-.5*abs(inv);
	float begin=max(.0,max(entry.x,max(entry.y,entry.z)));
	float end=min(length(local-eye),stop);
	if(end<=begin){discard;}
	vec3 focus=eye+dir*((begin+end)*.5);
	vec2 turn=focus.xy+.584*focus.yz;
	vec3 curl=textureLod(eddies,turn*.92+vec2(time_pair.w*.27,.0),.86).xyz-.5;
	vec3 twist=curl*(.047+.217*time_pair.w);
	float step_m=(end-begin)/10.;
	float optical=.0;
	float shade=.0;
	for(int j=0;j<10;j++){
		vec3 at=eye+dir*(begin+(float(j)+.5)*step_m);
		float amount=density(at+twist,time_pair.x);
		optical+=amount;
		shade+=amount*(.955+.47*at.y);
	}
	// Dissipate as the box expands. Backlighting from the sky keeps
	// thin edges pale without creating a solid grey blob at idle.
	float alpha=(1.-exp(-optical*step_m*.621))*tint.a;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	alpha*=1.25;
#endif
	ALBEDO=tint.rgb*clamp(shade/max(.001,optical),.71,1.24);
	ALPHA=min(.169,alpha);
}
