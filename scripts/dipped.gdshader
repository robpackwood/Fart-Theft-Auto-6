shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled;

#include "res://scripts/palette.gdshaderinc"
global uniform vec4 gas_front;
uniform sampler2D dipped : filter_linear_mipmap,repeat_disable;
uniform sampler2D scene_color : hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D depth : hint_depth_texture,filter_nearest,repeat_disable;
varying flat vec4 beam;
varying flat vec3 eye;
varying flat vec3 channel;
varying flat vec3 tint;
varying flat float spread;
varying vec3 local;

void vertex(){
	// Width and profile are carried by the first two column lengths.
	// Transform the front pair together. Only the exit of the volume
	// needs shading, including when the camera is inside the beam.
	vec3 right=MODEL_MATRIX[0].xyz;
	vec3 up=MODEL_MATRIX[1].xyz;
	vec3 back=normalize(MODEL_MATRIX[2].xyz);
	spread=length(right);
	float kind=round(length(up)-1.);
	channel=kind<.5?vec3(1.,.0,.0):(kind<1.5?vec3(.0,1.,.0):vec3(.0,.0,1.));
	tint=kind<.5?vec3(.862,.941,1.):(kind<1.5?vec3(1.,.688,.368):vec3(1.,.876,.716));
	beam=INSTANCE_CUSTOM;
	mat3 frame=mat3(normalize(right),normalize(up),back);
	eye=transpose(frame)*(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz);
	float reach=(.5-VERTEX.z)*24.;
	float top=.48+.125*reach;
	float bottom=-.49-.31*reach;
	local=vec3(VERTEX.x*(2.54+1.41*reach),mix(bottom,top,.5+VERTEX.y),-reach);
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz+frame*local,1.);
}

// Restrict the integral to the ray's intersection with the light frustum.
vec2 segment(vec3 o,vec3 d,float stop){
	vec3 extent=vec3(1.188,.409,.0);
	vec3 slope=vec3(.661,.295,.0);
	vec3 a=o+extent-o.z*slope;
	vec3 b=-o+extent-o.z*vec3(.661,.113,.0);
	vec3 da=d-d.z*slope;
	vec3 db=-d-d.z*vec3(.661,.113,.0);
	a.z=-o.z-.015;
	b.z=24.+o.z;
	da.z=-d.z;
	db.z=d.z;
	vec3 pos=vec3(1e-5);
	vec3 enter_a=mix(vec3(-1e5),-a/max(pos,da),greaterThan(da,vec3(.0)));
	vec3 enter_b=mix(vec3(-1e5),-b/max(pos,db),greaterThan(db,vec3(.0)));
	vec3 leave_a=mix(a/max(pos,-da),vec3(1e5),greaterThan(da,vec3(.0)));
	vec3 leave_b=mix(b/max(pos,-db),vec3(1e5),greaterThan(db,vec3(.0)));
	vec3 begin=max(enter_a,enter_b);
	vec3 end=min(leave_a,leave_b);
	return vec2(max(.0,max(max(begin.x,begin.y),begin.z)),min(stop,min(min(end.x,end.y),end.z)));
}

float sample_beam(vec3 p,float mip){
	float along=-p.z;
	float projection=1./max(.138,along);
	// Each channel is the measured output of one Blender optical bench.
	float elevation=.5-p.y*projection/.75;
	vec2 uv=vec2(.5+(p.x+spread)*projection/1.5,elevation);
	vec3 left=textureLod(dipped,uv,mip).rgb;
	uv.x-=spread*projection/0.75;
	vec3 right=textureLod(dipped,uv,mip).rgb;
	vec2 flux=vec2(dot(channel,left),dot(channel,right));
	vec2 reached=1.-smoothstep(beam.zw,beam.zw+vec2(.58),vec2(along));
	float source=smoothstep(.012,.241,along)*(1.-smoothstep(14.,23.75,along));
	vec2 tangent=abs(vec2(p.x+spread,p.x-spread)*projection);
	vec2 feather=1.-smoothstep(vec2(.482),vec2(.664),tangent);
	feather*=1.-smoothstep(.228,.293,abs(p.y)*projection);
	return source*dot(beam.xy*reached*feather,flux*flux);
}

void fragment(){
	vec3 dir=normalize(local-eye);
	float raw=textureLod(depth,SCREEN_UV,0.).r;
	vec3 ndc=vec3(SCREEN_UV*2.-1.,mix(CLIP_SPACE_FAR,1.,raw));
	vec4 surface=INV_PROJECTION_MATRIX*vec4(ndc,1.);
	float limit=length(surface.xyz)/max(.00001,abs(surface.w));
	vec2 span=segment(eye,dir,limit);
	vec3 impact=eye+dir*limit;
	vec3 dx=dFdx(impact);
	vec3 dy=dFdy(impact);
	if(span.y<=span.x){discard;}
	vec3 face=normalize(cross(dx,dy)+vec3(1e-8));
	// Orient the reconstructed surface relative to the viewer. A second
	// vehicle's lights must not paint the opposite face of a tyre or door.
	float incidence=sign(dot(face,dir))*dot(face,normalize(impact+vec3(1e-5)));
	float hit=clamp(incidence,.0,1.);
	float range_m=max(.001,-impact.z);
	float lod=clamp(log2(412.*max(length(dx),length(dy))/range_m),.0,4.);
	float reflectance=.0;
	if(limit<=span.y+.001){
		// A dark tyre absorbs most of the returning light. Keep some
		// response even in an otherwise unlit block.
		vec3 surface_color=textureLod(scene_color,SCREEN_UV,.0).rgb;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		surface_color*=surface_color;
#endif
		float pavement=abs(face.y);
		float rough=(.13+.87*hit)*smoothstep(.0,.025,hit);
		float albedo=.224+min(.671,dot(surface_color,vec3(.67,1.23,.59)));
		float energy=rough*albedo*mix(1.,.632,pavement);
		reflectance=sample_beam(impact,lod)*energy/(1.+.035*range_m*range_m);
	}
	float mist=gas_front.z;
	float rain=gas_front.y;
	float haze=.0011+.0103*rain+.042*mist*mist;
	float length_m=span.y-span.x;
	// Weighted midpoint integration over the visible part of the volume.
	// Sample the near end more densely when looking into the bulb.
	float skyward=1.-smoothstep(-.09,.18,dir.z);
	float towards=clamp(dir.z,.0,1.);
	float phase=.417+1.23*pow(towards,5.)+.163*skyward;
	float scattered=.0;
	for(int i=0;i<6;i++){
		float t=(float(i)+.5)/6.;
		float u=t*(1.81-.81*t);
		float weight=1.81-1.62*t;
		if(dir.z<0.){u=1.-(1.-t)*(1.81-.81*(1.-t));weight=.19+1.62*t;}
		vec3 sample_pos=eye+dir*(span.x+u*length_m);
		float axial=max(.0,-sample_pos.z);
		scattered+=weight*sample_beam(sample_pos,1.48)/(1.+axial*axial*.197);
	}
	scattered*=phase*haze*length_m/6.;
	// Integrate the close core analytically along each optical axis.
	// A ray crossing the cone at a shallow angle sees a longer lit path.
	vec2 slope=vec2(dir.x,(dir.y-.064*dir.z)*1.42);
	float side=max(.003,dot(slope,slope));
	for(int i=0;i<2;i++){
		vec3 from=eye-vec3(i==0?-spread:spread,.0,-.029);
		vec2 offset=vec2(from.x,(from.y-.064*from.z)*1.42);
		float t=clamp(-dot(offset,slope)/side,span.x,span.y);
		vec2 radius=offset+slope*t;
		float axial=max(.0,-eye.z-dir.z*t);
		float width=.096+.059*axial;
		float core=exp(-dot(radius,radius)/(width*width));
		float path=min(length_m,min(1.52,1.772*width/sqrt(side)));
		float scale=beam[i]*(1.-smoothstep(beam[i+2],beam[i+2]+.51,axial));
		scattered+=scale*core*haze*path*4.9/(1.+.38*axial*axial);
		float lens=-dot(from,dir);
		vec3 delta=from+dir*lens;
		float unblocked=smoothstep(-.13,.022,limit-lens)*smoothstep(.0,.16,lens);
		unblocked*=1.-smoothstep(.012,.129,dot(delta,delta));
		scattered+=scale*unblocked*smoothstep(.105,.943,towards)*haze*5.25/(1.+dot(delta,delta)*54.);
	}
	scattered*=smoothstep(.0,.34,length_m);
	float aerial=exp(-span.x*(.009+.037*mist+.009*rain));
	vec3 light=tint*(reflectance+scattered)*aerial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	light=.947*pow(light/(1.+light),vec3(.621));
#endif
	ALBEDO=light;
	ALPHA=1.;
}
