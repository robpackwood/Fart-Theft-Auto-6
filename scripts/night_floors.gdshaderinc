// Wide rooms occupy whole mullion bays. The floor plan, light switch and
// color temperature have a stable address even when the camera crosses town.
uniform sampler2DArray night_floors : filter_linear_mipmap, repeat_disable;

#include "res://scripts/office_lighting.gdshaderinc"

// 24 Cycles views of each 41-bone walk. A small inset keeps adjacent
// tiles out of the mip chain. Fade a figure before it becomes a speck.
vec4 worker_pose(vec2 uv,float who,float phase,float mip){
	float frame=mod(phase,24.);
	float layer=32.+2.*who+floor(frame/12.);
	vec2 cell=vec2(mod(frame,6.),mod(floor(frame/6.),2.));
	vec2 at=(cell+clamp(uv,vec2(.023,.016),vec2(.977,.984)))/vec2(6.,2.);
	return textureLod(night_floors,vec3(at,layer),mip);
}

// Place a crossing behind the foreground desks, clipped by the side
// walls and ceiling. The corridor runs level across a whole suite.
vec3 late_worker(vec3 background, vec2 point, float seed, float width_m,
		float clock_s, float mip, float visibility){
	float freq=74.+floor(fract(53.63*seed)*54.);
	float seconds=fract(clock_s*(freq/3600.)+23.746*seed)*(3600./freq);
	float cycles=seconds*(.816+.151*fract(seed*37.37));
	// A stance-foot measurement of the exported Blender walk in metres.
	float center=1.45321*cycles-.69;
	if(center>width_m+.69){return background;}
	float flip=step(.5,fract(17.11*seed));
	float along=mix(point.x,1.-point.x,flip)*width_m-center;
	vec2 uv=vec2(.5+along/1.3,1.-(point.y*3.08+.05)/1.95);
	if(any(lessThan(uv,vec2(.0))) || any(greaterThan(uv,vec2(1.)))){return background;}
	float who=step(.5,fract(74.19*seed));
	float frame=24.*fract(cycles+seed*11.31);
	vec4 a=worker_pose(uv,who,floor(frame),mip);
	vec4 b=worker_pose(uv,who,floor(frame)+1.,mip);
	vec4 body=mix(a,b,fract(frame));
	float falloff=1.-smoothstep(.016,.071,point.y);
	float contact=falloff*(1.-smoothstep(.09,.55,abs(along)));
	return background*(1.-visibility*max(body.a,contact*.41))+body.rgb*visibility;
}

// Intersect the whole suite as a single box. The rear image sees the same
// furniture shadows as the front image. The foreground pass has pre-
// multiplied RGB and can be sampled right down to the last mip level.
vec3 workplace(vec2 start, vec2 ray, vec3 span, float layer, vec2 aa, float width_m, float clock_s) {
	float tenant=span.z;
	float hand=step(.5,fract(tenant*12.37));
	float pixel=max(aa.y,2.*aa.x/span.y);
	float mip=clamp(log2(max(1.,pixel*358.)),0.,8.);
	vec4 hit=room_hit(start,ray);
	vec3 result;
	// At street level a large part of the view is the ceiling. Use a
	// separately lit plan for it. Returning walls have doors, glazing or
	// acoustic panels instead of duplicating rear-wall art on both sides.
	vec2 rear_uv=vec2(mix(hit.x,1.-hit.x,hand),1.-hit.y);
	float inset=clamp(exp2(mip)/384.,.003,.25);
	if(hit.w<.5){
		result=textureLod(night_floors,vec3(rear_uv,layer),mip).rgb;
	}else if(hit.w<1.5){
		float face_id=step(.5,rear_uv.x);
		float wall=floor(mod(layer*.5,4.));
		if(layer==16. || layer==26.){wall=1.;}
		if(layer==20. || layer==28.){wall=2.;}
		if(layer==24.){wall=3.;}
		vec2 side=clamp(vec2(hit.z,rear_uv.y),vec2(inset),vec2(1.-inset));
		side.x=mix(1.-side.x,side.x,face_id)*.5+face_id*.5;
		result=textureLod(night_floors,vec3(side,36.+wall),min(mip,7.)).rgb;
		result*=.698+.14*hit.z;
	}else if(hit.w<2.5){
		float plan=mod(layer*.5,8.);
		if(layer==16. || layer==26.){plan=4.;}
		if(layer==20.){plan=1.;}
		if(layer==24.){plan=6.;}
		if(layer==28.){plan=7.;}
		vec2 cell=vec2(mod(plan,2.),mod(floor(plan*.5),2.));
		vec2 ceiling=clamp(vec2(rear_uv.x,hit.z),vec2(inset),vec2(1.-inset));
		result=textureLod(night_floors,vec3(.5*(cell+ceiling),40.+floor(plan*.25)),clamp(mip-1.,.0,6.)).rgb;
		result*=.824+.16*hit.z;
	}else{
		result=window_layer(75.,vec2(fract(hit.x*2.),hit.z),pixel,hand).rgb;
		result*=.526+.253*hit.z;
	}
	if(width_m>2.5 && hit.z>.51 && pixel<.049){
		float seen=smoothstep(.51,.571,hit.z)*(1.-smoothstep(.021,.049,pixel));
		vec2 at=start+ray*.51;
		float lod=clamp(log2(max(1.,pixel*285.)),0.,2.);
		result=late_worker(result,at,tenant,width_m,clock_s,lod,seen);
	}
	float distance_front=.291+.116*fract(tenant*17.);
	float visible=smoothstep(distance_front,distance_front+.037+pixel,hit.z);
	if(visible>.0){
		vec2 p=start+ray*distance_front;
		vec2 view=vec2(mix(p.x,1.-p.x,hand),1.-p.y);
		vec4 cutout=textureLod(night_floors,vec3(view,layer+1.),mip);
		result=result*(1.-visible*cutout.a)+cutout.rgb*visible;
	}
	float edge=min(min(hit.x,1.-hit.x),min(hit.y,1.-hit.y));
	float corner=.86+.14*smoothstep(.0,.071,edge+abs(1.-hit.z)*.28);
	return result*corner*(.63+.37*smoothstep(.01,.24,hit.z));
}

vec3 fitted_office(vec2 start, vec2 ray, vec3 span, float layer, vec2 aa){
	return workplace(start,ray,span,layer,aa,.0,.0);
}

vec3 office_view(vec2 start, vec2 ray, vec3 span, float level, vec2 aa) {
	float layer=2.*floor(fract(span.z*17.97+level*.238)*8.);
	return fitted_office(start,ray,span,layer,aa);
}

vec3 office_glass(vec3 span, vec2 grid, vec2 drift, vec2 aa, float level,
		float window_id, vec3 lamp, float power, vec3 sky, float grazing, vec3 trim,
		float width_m, float clock_s, vec2 facade) {
	vec2 cell=fract(grid);
	// Project the view in room units. At long range ease toward the
	// front elevation, leaving a steady projected silhouette.
	float footprint=max(aa.y,aa.x/span.y);
	float parallax=1.-smoothstep(.066,.259,footprint);
	vec2 start=vec2((grid.x-span.x)/span.y,cell.y);
	drift.x/=span.y;
	start=clamp(start+drift*.081,vec2(.0),vec2(1.));
	vec3 image=vec3(.17,.204,.25);
	if(power>.005 || footprint<.049){
		// Each floor starts at a fixed layout. Advance by three layouts
		// per bay so adjacent suites can never repeat, including on GL.
		float wall_id=2.-round(facade.x)-2.*round(facade.y);
		float layout_id=mod(5.+3.*span.x+5.*wall_id-floor(level*256.),16.);
		float layer=2.*layout_id;
		float corridor=power>.21?width_m:.0;
		vec3 lit=workplace(start,drift*3.54*parallax,span,layer,aa,corridor,clock_s);
		// Roller shades belong to a pane, even in open-plan offices.
		float drop=fract(34.73*window_id+6.63*level);
		float shade=smoothstep(1.-drop*.79-aa.y,1.-drop*.79+aa.y,cell.y)*step(.663,fract(window_id*6.491));
		float drape=cell.y*35.;
		float slat=(1.-smoothstep(.012,.031,aa.y))*(fract(drape)-.5);
		vec3 fabric=mix(vec3(.391,.436,.46),vec3(.714,.69,.639),level)*(.96+.47*slat);
		lit=mix(lit,fabric,shade*.769);
		image=art_color(lit);
	}
	vec3 ballast=art_color(lamp);
	vec3 tint=mix(vec3(.756,.845,1.),trim,.28);
	vec3 glass=sky*(.318+.62*grazing)*(.99-.47*power);
	float lower=.52+.48*smoothstep(.08,.51,cell.y);
	float ambient=mix(.016,.039,parallax);
	glass+=tint*ambient*(.36+.64*image);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// LDR blends emission in display space. Roll off the brightest desks
	// before the window combines with the glass reflection.
	vec3 emission=(image*.779+.018)*mix(power,sqrt(power),.74);
	emission*=1./(1.+max(vec3(.0),emission-.463)*1.217);
#else
	vec3 emission=power*(image*1.47+.027);
#endif
	glass+=ballast*emission*(.91+.17*lower)*(1.-.63*grazing);
	return glass;
}
