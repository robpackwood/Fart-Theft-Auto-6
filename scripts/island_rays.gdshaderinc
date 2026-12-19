// Uniform-grid traversal in world space. Each cell has the exact xz bounds
// of a building proxy and its roof elevation, independent of the view buffer.
// A third row holds palm positions and heights for local ground shade.
#ifndef ISLAND_RAYS
#define ISLAND_RAYS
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
			vec3 a = (vec3(bounds.x,0.0,bounds.y)-origin)*inverse_ray;
			vec3 b = (vec3(bounds.z,data.x,bounds.w)-origin)*inverse_ray;
			vec3 near_p = min(a,b), far_p = max(a,b);
			float hit = max(max(near_p.x,near_p.z),near_p.y);
			if(hit>0.025 && hit < end_at && hit < min(min(far_p.x,far_p.z),far_p.y)) {
				if(shadow_ray){ return vec3(1.0-smoothstep(78.0,113.0,hit)); }
				vec3 p = origin + hit*ray;
				bool xface = near_p.x > near_p.z;
				vec3 n = (xface ? vec3(-sign(ray.x),0,0) : vec3(0,0,-sign(ray.z)));
				bool roof = near_p.y >= hit;
				if (roof) { n = vec3(0,1,0); }
				vec2 wall = vec2(xface?p.z-bounds.y:p.x-bounds.x,p.y);
				float extent = xface ? bounds.w-bounds.y : bounds.z-bounds.x;
				float module = mix(1.83,2.6,data.y);
				vec2 grid = vec2(wall.x*max(2.0,round(extent/module))/max(.1,extent),wall.y/3.08);
				vec2 pane = abs(fract(grid)-0.5);
				float detail = (1.0-smoothstep(46.0,270.0,hit))*(1.0-blur);
				float spread = .015+.12*blur+.08*(1.-detail);
				float aperture = .36+.061*data.w;
				float glass = (1.-smoothstep(aperture-spread,aperture+spread,max(pane.x,pane.y))) * (roof?0.0:1.0);
				float sunward = max(0.0,dot(n,gas_sun.xyz));
				vec3 surface = data.yzw * (0.19 + day * (0.52+0.44*sunward));
				float tenant = room_lottery(floor(grid)+vec2(cell)*1.8);
				float lamps = step(0.52,tenant);
				vec3 lamp = mix(vec3(1.36,0.84,0.40),vec3(0.69,0.94,1.26),step(.69,room_lottery(vec2(cell)+floor(grid.y)*.67)));
				vec3 window = sky*mix(vec3(0.33,0.48,0.67),data.yzw,.25) + (1.0-day)*lamps*lamp;
				// Recessed mullions and shadowed spandrels are visible in the
				// opposite glass. Drop that frequency before rays undersample it.
				float fine = (1.-smoothstep(18.,56.,hit))*(1.-smoothstep(.06,.35,blur));
				float sash = 1.-smoothstep(.004,.021+spread,min(pane.x,abs(pane.y-.245)));
				float bar = 1.-smoothstep(.004,.022+spread,abs(max(pane.x,pane.y)-aperture));
				float blind = smoothstep(.65,.73,tenant)*(1.-smoothstep(.61,.65,fract(grid.y)));
				window *= .83+.29*tenant+.18*smoothstep(.0,.49,pane.y);
				window = mix(window,lamp*(.22+.15*day),fine*blind*.46);
				window *= 1.-.49*sash*fine;
				surface *= 1.-.27*fine*(1.-smoothstep(.02,.10,pane.y));
				surface = mix(surface,window,mix(0.37,glass,detail))*(1.-.36*bar*fine);
				float sign_strip = (1.0-smoothstep(0.08,0.25,abs(p.y-3.37))) * detail;
				surface += sign_strip * mix(vec3(0.03,0.68,0.84),vec3(1.0,0.20,0.08),step(0.49,data.y)) * (1.0-0.81*day);
				return art_color(mix(surface,gas_horizon,smoothstep(32.0,350.0,hit)*0.89));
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
	return art_color(sky);
}
vec3 trace_city(vec3 origin, vec3 ray, float blur) {
	return query_city(origin,ray,blur,false);
}
#endif
