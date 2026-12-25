// Uniform-grid traversal in world space. Each cell has the exact xz bounds
// of a building proxy and its roof elevation, independent of the view buffer.
// Palms occupy the third plane. Upper walls and floor heights follow.
#ifndef ISLAND_RAYS
#define ISLAND_RAYS
#ifndef FROSTED_COAT
#include "res://scripts/storm.gdshaderinc"
#endif
#include "res://scripts/office_lighting.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#ifdef REFLECT_SHOPS
#include "res://scripts/reflect_shop.gdshaderinc"
#endif
global uniform bool gas_rt;
global uniform sampler2D gas_grid : filter_nearest, repeat_disable;
global uniform vec4 gas_sun;
global uniform vec3 gas_sky;
global uniform vec3 gas_horizon;

float room_lottery(vec2 seed) {
	vec3 a = fract(seed.xyx * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x+a.y)*a.z);
}

// Intersect the lower block and the recessed upper walls independently.
// A single full-height box hides the terrace and can reflect a neighboring
// suite on a pane that should be seeing sky.
float block_entry(vec3 origin,vec3 inv_dir,vec4 room_bounds,vec2 heights,out vec3 planes){
	vec3 a=(vec3(room_bounds.x,heights.x,room_bounds.y)-origin)*inv_dir;
	vec3 b=(vec3(room_bounds.z,heights.y,room_bounds.w)-origin)*inv_dir;
	planes=min(a,b);
	vec3 leave=max(a,b);
	float enter=max(max(planes.x,planes.z),planes.y);
	if(enter<=.025 || enter>=min(min(leave.x,leave.z),leave.y)){return 500.;}
	return enter;
}

// Read additional plates only for the first occupied lot the ray
// intersects. Older / synthetic grids have only the first three planes.
float tower_entry(vec3 origin,vec3 inv_dir,ivec2 slot,inout vec4 bounds,float roof,
		out vec3 planes,out vec4 levels){
	levels=vec4(0.);
	float hit=block_entry(origin,inv_dir,bounds,vec2(.0,roof),planes);
	bool inside=all(greaterThan(origin.xz,bounds.xy)) && all(lessThan(origin.xz,bounds.zw));
	if((hit>400. && !inside) || textureSize(gas_grid,0).y<480){return hit;}
	levels=texelFetch(gas_grid,slot+ivec2(0,384),0);
	if(levels.y<.1){return hit;}
	float terrace=levels.x+levels.y;
	vec4 above=texelFetch(gas_grid,slot+ivec2(0,288),0);
	vec3 upper;
	float low=block_entry(origin,inv_dir,bounds,vec2(.0,terrace),planes);
	float high=block_entry(origin,inv_dir,above,vec2(terrace,roof),upper);
	if(high<low){
		bounds=above;
		planes=upper;
		return high;
	}
	return low;
}

// A small reflected window needs the correct floor switch, tint and
// shade position. Approximate the desk and ceiling rather than sampling
// full-size room textures on every lacquered surface in the scene.
vec3 reflected_office(vec2 grid,float bays,vec2 lot,vec2 facade,vec3 sky,
		float pane_key,float spread,float fine,float current){
	float row=max(.0,floor(grid.y));
	float level=office_key(lot,row,1.);
	vec3 span=office_span(grid,bays,level,lot,row,facade);
	vec4 tint=office_lamp(span,level,office_key(lot,0.,0.),pane_key);
	vec2 uv=fract(grid);
	float shade=smoothstep(1.-fract(34.73*pane_key+6.63*level)*.79-spread,
		1.-fract(34.73*pane_key+6.63*level)*.79+spread,uv.y)*step(.663,fract(pane_key*6.491));
	float upper=smoothstep(.18,.93,uv.y);
	float desk=1.-smoothstep(.26-spread,.39+spread,uv.y);
	float chair=1.-smoothstep(.09,.24+spread,abs(uv.x-.26-.42*fract(39.*span.z)));
	float panel=1.-smoothstep(.032,.083+spread,abs(uv.y-.784));
	float cove=panel*(1.-smoothstep(.22,.31+spread,abs(uv.x-.5)));
	float detail=.88+.39*cove-.29*shade-.28*desk-.43*chair*(1.-upper);
	float bounce=mix(.69,.59+.36*upper,fine)*mix(.82,detail,fine);
	// A sleeping screen should stay dim in dark glass.
	float dimmer=mix(tint.a,sqrt(tint.a),smoothstep(.081,.37,tint.a));
	vec3 room=tint.rgb*bounce*dimmer*current;
	return room+sky*vec3(.20,.32,.49)+vec3(.039,.052,.071);
}

// Matching curtain silhouettes give even a small reflection a sense of
// depth. Drop narrow vertical detail before it aliases across a hood.
vec3 reflected_flat(vec2 grid,vec2 facade,float pattern,vec3 sky,float tenant,
		float spread,float fine,float current){
	float level=room_lottery(vec2(floor(grid.y),pattern*39.)+facade*3.7);
	float power=suite_power(floor(grid.x),tenant,level,pattern,false);
	vec3 tint=suite_lamps(tenant,level,pattern,false);
	vec2 uv=fract(grid);
	float shift=mix(.29,.68,fract(8.5*tenant));
	float width=.103+.11*level;
	float curtain=(1.-smoothstep(width-spread,width+spread,abs(uv.x-shift)))*step(.62,fract(tenant*11.8));
	float parapet=1.-smoothstep(.14,.39+.15*shift,uv.y);
	float low=1.-smoothstep(.16,.44,uv.y);
	float lamp=1.-smoothstep(.04,.39,length(uv-vec2(.25+.5*fract(tenant*7.4),.81)));
	float room=.91+fine*(.22*lamp-.36*curtain-.23*parapet-.26*low);
	return tint*room*power*.856*current+sky*.31+vec3(.04,.045,.052);
}

// Advance to each successive 23 m lot boundary. Use a three-axis slab
// test within occupied cells, including the roof for downward reflections.
vec3 query_city(vec3 origin, vec3 ray, float blur, bool shadow_ray) {
	vec3 inverse_ray = mix(vec3(-1.0), vec3(1.0), greaterThanEqual(ray,vec3(0.0))) / max(abs(ray),vec3(0.00001));
	ivec2 cell = ivec2(floor(origin.xz / 23.0));
	ivec2 step_dir = ivec2(sign(inverse_ray.xz));
	vec2 span = abs(inverse_ray.xz) * 23.0;
	vec2 next = (23.0 * (vec2(cell) + step(vec2(0.0),ray.xz)) - origin.xz) * inverse_ray.xz;
	float end_at = min(345.0, ray.y < -0.001 ? -origin.y * inverse_ray.y : (125.0 - origin.y) * inverse_ray.y);
	if(shadow_ray){end_at=min(end_at,113.0);}
	vec3 sky = mix(gas_horizon,gas_sky,smoothstep(0.03,0.92,ray.y));
	float sunlight = max(0.0,dot(ray,gas_sun.xyz));
	float day = max(0.0,gas_sun.w);
	sky += vec3(1.0,0.81,0.53) * day * (0.38*pow(sunlight,19.0) + 2.2*pow(sunlight, 38.0 / max(0.018,blur)));
	for(int k=0;k<21;k++){
		ivec2 slot=cell+ivec2(48);
		if(any(lessThan(slot,ivec2(0))) || any(greaterThanEqual(slot,ivec2(96)))) { break; }
		vec4 bounds = texelFetch(gas_grid,slot,0);
		if (bounds.w>bounds.y) {
			vec4 data = texelFetch(gas_grid,slot+ivec2(0,96),0);
			vec3 near_p;
			vec4 levels;
			float hit=tower_entry(origin,inverse_ray,slot,bounds,data.x,near_p,levels);
			if(hit<end_at){
				if(shadow_ray){ return vec3(1.0-smoothstep(78.0,113.0,hit)); }
				vec3 p = origin + hit*ray;
				bool xface = near_p.x > near_p.z;
				vec3 n = (xface ? vec3(-sign(ray.x),0,0) : vec3(0,0,-sign(ray.z)));
				bool roof = near_p.y >= hit;
				if (roof) { n = vec3(0,1,0); }
				vec2 wall = vec2(xface?p.z-bounds.y:p.x-bounds.x,p.y);
				float extent = xface ? bounds.w-bounds.y : bounds.z-bounds.x;
				bool office=levels.z>2.5 && !roof;
				vec2 address=(bounds.xy+bounds.zw)*.5;
				float pattern=office_key(address,0.,91.);
				float module=mix(1.83,2.6,data.y);
				if(levels.z>.5){
					module=office?office_module(address):(levels.z>1.5?mix(2.11,2.78,pattern):mix(2.61,3.39,pattern));
				}
				float bays=max(2.0,round(extent/module));
				vec2 grid=vec2(wall.x*bays/max(.1,extent),(wall.y-levels.x)/3.08);
				vec2 pane = abs(fract(grid)-0.5);
				float detail = (1.0-smoothstep(46.0,270.0,hit))*(1.0-blur);
				float spread = .025+.19*blur+.106*(1.-detail);
				float aperture = .36+.061*data.w;
				if(levels.z>.5){aperture=office?.422:(levels.z>1.5?.301:.283);}
				float glass = (1.-smoothstep(aperture-spread,aperture+spread,max(pane.x,pane.y))) * (roof?0.0:1.0);
				float sunward = max(0.0,dot(n,gas_sun.xyz));
				vec3 surface = data.yzw * (0.19 + day * (0.52+0.44*sunward));
#ifndef FROSTED_COAT
				if(gas_air.w>.001){
					vec3 source=normalize(vec3(gas_strike.x,gas_strike.w*.73,gas_strike.y));
					surface+=data.yzw*vec3(.43,.54,.75)*gas_air.w*max(.0,dot(n,source));
				}
#endif
				float tenant = room_lottery(floor(grid)+vec2(cell)*1.8);
				float supply=city_supply(p);
				float lamps=step(.52,tenant)*supply;
				vec3 lamp = mix(vec3(1.36,0.84,0.40),vec3(0.69,0.94,1.26),step(.69,room_lottery(vec2(cell)+floor(grid.y)*.67)));
				vec3 window = sky*mix(vec3(0.33,0.48,0.67),data.yzw,.25) + (1.0-day)*lamps*lamp;
				// Recessed mullions and shadowed spandrels are visible in the
				// opposite glass. Drop that frequency before rays undersample it.
				float fine = (1.-smoothstep(18.,56.,hit))*(1.-smoothstep(.06,.35,blur));
				float sash = 1.-smoothstep(.004,.021+spread,min(pane.x,abs(pane.y-.245)));
				float bar = 1.-smoothstep(.004,.022+spread,abs(max(pane.x,pane.y)-aperture));
				float blind = smoothstep(.65,.73,tenant)*(1.-smoothstep(.61,.65,fract(grid.y)));
				window *= .83+.29*tenant+.18*smoothstep(.0,.49,pane.y);
				window=mix(window,lamp*(.22*supply+.15*day),fine*blind*.46);
				if(!roof && levels.z>.5 && day<.97){
					float pane_key=room_lottery(floor(grid)+floor(address*.71)+n.xz*7.);
					vec3 lit=office?reflected_office(grid,bays,address,n.xz,sky,pane_key,spread,fine,supply):
						reflected_flat(grid,n.xz,pattern,sky,pane_key,spread,fine,supply);
					window=mix(lit,window,day);
				}
				window *= 1.-.49*sash*fine;
				surface *= 1.-.27*fine*(1.-smoothstep(.02,.10,pane.y));
				surface = mix(surface,window,mix(0.37,glass,detail))*(1.-.36*bar*fine);
				float sign_strip = (1.0-smoothstep(0.08,0.25,abs(p.y-3.37))) * detail;
				surface += sign_strip * (levels.z>.5?.11:1.) * mix(vec3(0.03,0.68,0.84),vec3(1.0,0.20,0.08),step(0.49,data.y)) * (1.0-0.81*day)*supply;
				vec3 proxy=art_color(mix(surface,gas_horizon,smoothstep(32.0,350.0,hit)*0.89));
#ifdef REFLECT_SHOPS
				if(!roof && p.y<9.6 && hit<82.)return counter_light(proxy,p,n,address,levels.w,day,supply,hit,blur);
#endif
				return proxy;
			}
		}
		if (min(next.x,next.y) > end_at) {break;}
		if (next.x<next.y) { cell.x += step_dir.x; next.x+=span.x; }
		else { cell.y += step_dir.y; next.y+=span.y; }
	}
	if(shadow_ray){ return vec3(0.0); }
	if(ray.y < 0.0) {
		vec2 street = abs(mod((origin + ray * end_at).xz + 11.5,23.0) - 11.5);
		vec3 street_tone = mix(vec3(0.19,0.20,0.22),vec3(0.49,0.45,0.41),smoothstep(4.0,4.5,min(street.x,street.y)));
		sky = mix(sky,street_tone*(day*0.83+0.17),smoothstep(0.0,0.11,-ray.y));
	}
	vec3 color=art_color(sky);
#ifndef FROSTED_COAT
	color+=reflected_strike(ray,blur);
#endif
	return color;
}
vec3 trace_city(vec3 origin, vec3 ray, float blur) {
	return query_city(origin,ray,blur,false);
}
#endif
