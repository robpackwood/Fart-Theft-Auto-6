// Wide rooms occupy whole mullion bays. The floor plan, light switch and
// color temperature have a stable address even when the camera crosses town.
uniform sampler2DArray night_floors : filter_linear_mipmap, repeat_disable;

// Multimesh tint precision differs on GL and Metal. Use the 23 m city
// grid for the light switches so both builds give the same tenant a key.
float office_key(vec2 origin, float level, float stream){
	ivec2 tile=ivec2(floor(origin/23.))+ivec2(128);
	uint code=uint(tile.x+tile.y*256)+uint(level)*65536u+uint(stream)*4194304u;
	code^=code>>16u;
	code*=0x7feb352du;
	code^=code>>15u;
	code*=0x846ca68bu;
	code^=code>>16u;
	return float(code&65535u)*(1./65536.);
}

vec3 office_span(vec2 grid, float bays, float level, vec2 origin, float row, vec2 facade) {
	// Distribute any spare bays instead of clipping the end of a room.
	float count=max(1.,round(bays/mix(2.41,3.78,level)));
	float index=floor(clamp(floor(grid.x),0.,bays-1.)*count/bays);
	float left=ceil(index*bays/count);
	float right=ceil((1.+index)*bays/count);
	float side=2.+facade.x+facade.y*2.;
	float tenant=office_key(origin,row,2.+index+side*16.);
	return vec3(left,right-left,tenant);
}

vec4 office_lamp(vec3 span, float level, float address, float bay) {
	float tenant=span.z;
	// Some floors are left to the cleaners, others run late. Neighboring
	// desks share lights. Closed doors and dimmer settings break long runs.
	float business=fract(7.63*address+.11);
	float shift=.47*level+.38*tenant+.15*business;
	float occupancy=step(.571,shift);
	float linger=fract(tenant*43.13);
	if(linger<.112){
		float phase=fract(TIME*(37./3600.)+level+tenant*8.34);
		float active_time=smoothstep(.008,.04,phase)*(1.-smoothstep(.42,.452,phase));
		occupancy=mix(occupancy,1.-occupancy,active_time);
	}
	float light=mix(.39,1.14,fract(tenant*5.117+address+.32*level));
	light*=mix(.86,1.05,fract(bay*13.79+tenant));
	float standby=step(.83,fract(tenant*3.378+level*2.14))*.077;
	float warm=fract(address*6.29+level*.371)*.68+tenant*.32;
	vec3 color=mix(vec3(.625,.81,1.),vec3(.989,.98,.874),smoothstep(.17,.57,warm));
	color=mix(color,vec3(1.,.653,.347),smoothstep(.58,.811,warm));
	return vec4(color,mix(standby,light,occupancy));
}

// Intersect the whole suite as a single box. The rear image sees the same
// furniture shadows as the front image. The foreground pass has pre-
// multiplied RGB and can be sampled right down to the last mip level.
vec3 fitted_office(vec2 start, vec2 ray, vec3 span, float layer, vec2 aa) {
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

vec3 office_view(vec2 start, vec2 ray, vec3 span, float level, vec2 aa) {
	float layer=2.*floor(fract(span.z*17.97+level*.238)*8.);
	return fitted_office(start,ray,span,layer,aa);
}

vec3 office_glass(vec3 span, vec2 grid, vec2 drift, vec2 aa, float level,
		float window_id, vec3 lamp, float power, vec3 sky, float grazing, vec3 trim) {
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
		vec3 lit=office_view(start,drift*3.54*parallax,span,level,aa);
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
