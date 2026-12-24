// Wide rooms occupy whole mullion bays. The floor plan, light switch and
// color temperature have a stable address even when the camera crosses town.
uniform sampler2DArray night_floors : filter_linear_mipmap, repeat_disable;

#include "res://scripts/office_lighting.gdshaderinc"

// 24 Cycles views of each 41-bone walk. A small inset keeps adjacent
// tiles out of the mip chain. Fade a figure before it becomes a speck.
vec4 worker_pose(vec2 uv,float who,float phase,float mip){
	float frame=mod(phase,24.);
	float layer=16.+2.*who+floor(frame/12.);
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
	if(hit.w>=2.){
		// Ceiling and parquet come from the adjoining room set.
		vec2 p=vec2(fract(hit.x*2.),hit.z);
		result=window_layer(hit.w<2.5?74.:75.,p,pixel,hand).rgb;
		if(hit.w<2.5){
			vec2 fitting=abs(vec2(fract(hit.x*3.)-.5,hit.z-.56));
			float panel=interior_rect(fitting,vec2(.372,.116),min(.34,pixel*1.27));
			result=result*(.646+.23*hit.z)+vec3(1.,.973,.887)*panel*.57;
		}else{
			result*=.526+.253*hit.z;
		}
	}else{
		float side=step(.5,hit.w);
		float x=mix(hit.x,mix(hit.z,1.-hit.z,step(.5,hit.x))*.41+.23,side);
		vec2 p=vec2(mix(x,1.-x,hand),1.-hit.y);
		result=textureLod(night_floors,vec3(p,layer),mip).rgb;
		result=mix(result,result*.327+vec3(.174,.179,.192),side);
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
		float width_m, float clock_s) {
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
		float layer=2.*floor(fract(span.z*17.97+level*.238)*8.);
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
