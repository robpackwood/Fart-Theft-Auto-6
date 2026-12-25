shader_type spatial;
// Draw the far side of a bounded volume, including from inside it.
// The visible interval ends at the first opaque pixel of the street.
render_mode cull_front,shadows_disabled,depth_draw_never,depth_test_disabled,ambient_light_disabled,blend_mix;
#include "res://scripts/palette.gdshaderinc"

global uniform vec4 gas_sun;
uniform sampler2D street_depth : hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler3D eddies : repeat_enable,filter_linear;
uniform sampler3D pulse : repeat_disable,filter_linear;
uniform vec4 state=vec4(.0,1.,.0,.0);
uniform vec3 shear=vec3(.0);
uniform mat3 circulation=mat3(1.);
varying vec3 local;
varying flat vec3 eye;
varying flat mat3 axes;
varying flat vec3 frame_a;
varying flat vec3 frame_b;
varying flat vec3 extent;
varying flat float transition;
varying vec3 radiance;

vec3 block(float f){
	return vec3(mod(f,4.),mod(floor(.25*f),4.),floor(f*.0625));
}

void vertex(){
	local=VERTEX;
	mat3 basis=mat3(MODEL_MATRIX);
	extent=vec3(length(basis[0]),length(basis[1]),length(basis[2]));
	mat3 orientation=mat3(basis[0]/extent.x,basis[1]/extent.y,basis[2]/extent.z);
	axes=mat3(VIEW_MATRIX)*orientation;
	eye=((CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz)*orientation)/extent;
	float frame=31.*(sqrt(.4096+1.44*clamp(state.x,.0,1.))-.64)/.72;
	frame_a=block(floor(frame));
	frame_b=block(min(31.,floor(frame)+1.));
	transition=fract(frame);
}

void fragment(){
	float distance_to_box=length(VERTEX);
	vec3 d=(local-eye)/max(distance_to_box,.0001);
	vec3 inv=mix(vec3(-1.),vec3(1.),greaterThanEqual(d,vec3(.0)))/max(abs(d),vec3(.00001));
	vec3 front=min((vec3(-.5)-eye)*inv,(vec3(.5)-eye)*inv);
	float entry=max(.0,max(front.x,max(front.y,front.z)));
	float raw=textureLod(street_depth,SCREEN_UV,.0).r;
	vec4 target=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,mix(CLIP_SPACE_FAR,1.,raw),1.);
	float limit=length(target.xyz)/max(.00001,abs(target.w));
	float end_t=min(distance_to_box,limit);
	// Reject empty corners, including when this box fills the screen.
	float d2=dot(d,d);
	float peak=-dot(eye,d)/d2;
	vec3 closest=eye+peak*d;
	float inside=.263-dot(closest,closest);
	if(inside<=.0)discard;
	float reach=sqrt(inside/d2);
	entry=max(entry,peak-reach);
	end_t=min(end_t,peak+reach);
	if(end_t<=entry)discard;
	float age=state.x;
	float segment=end_t-entry;
	float depth=segment*length(d);
	float radius=length(extent)*.57735;
	float detail=(1.-smoothstep(3.7,14.,distance_to_box/radius))*(1.-smoothstep(.184,.62,age));
	detail*=smoothstep(.37,.93,state.y);
	float fine=detail*(1.-state.w*.5);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	int steps=clamp(int(ceil(depth*(4.+fine*11.))),3,16);
#else
	int steps=clamp(int(ceil(depth*(4.+fine*9.))),3,14);
#endif
	float stride=segment/float(steps);
	float random=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	float t=entry+stride*(.213+.574*random);
	float optical=depth/float(steps)*state.y*(14.7-6.3*age);
	float transmit=1.;
	vec3 escape=vec3(.0);
	vec2 mean=vec2(.0);
	// The airflow bends the leading edge. A faster cross-current also
	// folds the sides into the passing car's slipstream.
	vec3 inflow=circulation*eye;
	vec3 drift=circulation*d;
	vec3 offset=vec3(2.1,4.1,-2.7)*age+state.z;
	for(int i=0;i<steps;i++){
		vec3 p=eye+d*t;
		vec3 q=inflow+drift*t;
		q.xz-=shear.xz*(p.y+.38*dot(p,p));
		q.y+=shear.y*p.x;
		q+=sin(p.zxy*15.3+offset)*(.009+.013*age+.008*state.w);
		vec3 roll=q*1.67+shear*age-offset*.033;
		vec4 curl=textureLod(eddies,roll,.0)-.5;
		vec4 thread=vec4(.0);
		if(fine>.03)thread=(textureLod(eddies,roll.yzx*3.73+curl.xyz*.128+offset*.079,.0)-.5)*smoothstep(.03,.39,fine);
		q+=curl.xyz*(.116+.097*age)+thread.xyz*.032;
		float fade=1.-smoothstep(.184,.262,dot(p,p));
		vec3 cell=clamp(q+.5,vec3(.009),vec3(.991));
		vec3 layout=vec3(.25,.25,.5);
		vec4 left=textureLod(pulse,(frame_a+cell)*layout,.0);
		vec4 right=textureLod(pulse,(frame_b+cell)*layout,.0);
		vec4 fog=mix(left,right,transition);
		float density=fog.r*clamp(.871+(curl.a+thread.a*.87)*(2.5-fog.r),.0,2.1);
		float absorb=1.-exp(-optical*density*fade);
		float weight=absorb*transmit;
		vec3 lit=mix(left.gba*left.r,right.gba*right.r,transition)/max(.0001,fog.r);
		escape+=weight*(lit*2.-1.+curl.xyz*.81+thread.xyz*.85);
		mean+=vec2(t,density)*weight;
		transmit-=weight;
		if(transmit<.013)break;
		t+=stride;
	}
	float coverage=1.-transmit;
	float opacity=coverage*(1.-smoothstep(.071,.943,age))*(1.-.48*state.w);
	if(opacity<.004)discard;
	escape/=coverage;
	mean/=coverage;
	float interior=clamp(mean.y+.364*coverage,.0,1.);
	vec3 tint=mix(vec3(.73,.886,.265),vec3(.293,.523,.057),interior);
	vec3 axis=axes*escape;
	radiance=axis;
	NORMAL=normalize(axis+vec3(.0,.0,.001));
	// Local lights should see the scattering centre, not the back wall.
	LIGHT_VERTEX=VERTEX*(mean.x/distance_to_box);
	ALBEDO=art_color(tint);
	EMISSION=ALBEDO*(.392+.024*gas_sun.w);
	ALPHA=opacity;
}

void light(){
	float visible=clamp(.421+.69*dot(radiance,LIGHT),.06,1.);
	float forward=max(.0,-dot(VIEW,LIGHT));
	float silver=forward*forward*forward*forward;
	float exposure=LIGHT_IS_DIRECTIONAL?.357:.72;
	DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*visible*exposure;
	SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*(visible*visible*(.028+.16*silver))*vec3(.879,1.,.282);
}
