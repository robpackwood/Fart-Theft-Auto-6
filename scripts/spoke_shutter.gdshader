shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D scene : hint_screen_texture,filter_linear,repeat_disable;

varying flat vec3 hub;
varying flat vec3 axis;
varying flat vec3 right;
varying flat vec3 upward;
varying flat vec4 exposure;
varying flat float incidence;
varying vec2 spoke;
varying flat vec3 eye_local;

vec3 clip_point(vec4 p){return p.xyw;}

void vertex(){
	mat4 clip=PROJECTION_MATRIX*MODELVIEW_MATRIX;
	hub=clip_point(clip[3]);
	axis=clip_point(clip[0]);
	upward=clip_point(clip[1]);
	right=clip_point(clip[2]);
	spoke=VERTEX.yz;
	exposure=INSTANCE_CUSTOM;
	vec3 outward=normalize(MODEL_MATRIX[0].xyz);
	vec3 eye=CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz;
	mat3 frame=mat3(MODEL_MATRIX);
	eye_local=(transpose(frame)*eye)/vec3(dot(frame[0],frame[0]),dot(frame[1],frame[1]),dot(frame[2],frame[2]));
	incidence=smoothstep(.294,.649,dot(outward,normalize(eye)))*(1.-smoothstep(12.,18.,length(eye)));
}

vec3 sample_light(vec2 at){
	vec3 light=textureLod(scene,at,.0).rgb;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	light*=light;
#endif
	return light;
}

// The red enamel belongs to the stationary caliper, not the rotor.
float stationary(vec3 c){
	return smoothstep(.009,.061,c.r-max(c.g,c.b))*smoothstep(1.49,2.27,c.r/max(max(c.g,c.b),.004));
}

void fragment(){
	// Intersect the view ray with the dished spoke surface behind
	// the guard disc. At oblique angles the hub is off the disc centre.
	float surface=exposure.z;
	vec2 at=spoke;
	for(int i=0;i<3;i++){
		at=spoke+(eye_local.yz-spoke)*(surface-.128)/max(.04,eye_local.x-.128);
		float r=length(at);
		surface=mix(exposure.y,exposure.z,smoothstep(.065,.131,r));
		surface=mix(surface,exposure.w,smoothstep(.131,.185,r));
	}
	float radius=length(at);
	vec3 centre=hub+axis*surface;
	vec3 offset=at.x*upward+at.y*right;
	vec3 tangent=at.x*right-at.y*upward;
	vec3 start=centre+offset;
	vec2 initial=start.xy/start.z;
	float aperture=exposure.x;
	float step_rad=aperture/20.;
	vec2 rotate_by=vec2(cos(step_rad),sin(step_rad));
	vec2 turn=vec2(cos(.5*aperture),-sin(.5*aperture));
	vec3 sharp=sample_light(SCREEN_UV);
	vec3 total=vec3(.0);
	float weight=.0;
	float arc_pixels=.0;
	for(int sample_id=0;sample_id<21;sample_id++){
		vec3 current=centre+offset*turn.x+tangent*turn.y;
		vec2 travel=(current.xy/current.z-initial)*.5;
		vec2 target=SCREEN_UV+travel;
		vec2 border=min(target,1.-target);
		vec3 source=sample_light(target);
		float accept=step(.0,min(border.x,border.y))*(1.-stationary(source));
		accept*=1.-.64*smoothstep(7.,11.,abs(float(sample_id)-10.));
		total+=source*accept;
		weight+=accept;
		if(sample_id==0)arc_pixels=length(travel*VIEWPORT_SIZE);
		turn=mat2(rotate_by,vec2(-rotate_by.y,rotate_by.x))*turn;
	}
	float alpha=smoothstep(.012,.042,radius)*(1.-smoothstep(.217,.252,radius));
	alpha*=incidence*smoothstep(.511,2.16,arc_pixels)*smoothstep(.031,.116,aperture);
	alpha*=1.-.88*stationary(sharp);
	vec3 light=weight>.5?total/weight:sharp;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	light=sqrt(max(light,vec3(.0)));
	// The LDR screen copy loses part of the low-intensity glints in
	// the pressed steel recesses. Roll the correction off before mid-grey.
	light*=1.+.146*(1.-smoothstep(.073,.192,max(max(light.r,light.g),light.b)));
#endif
	ALBEDO=light;
	ALPHA=alpha*.965;
}
