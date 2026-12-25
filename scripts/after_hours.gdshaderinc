// Stable keys come from the facade, never from the camera. Evening
// activity groups office bays together and leaves apartments independent.
// The phase repeats over Godot's default shader clock period.
#ifndef AFTER_HOURS
#define AFTER_HOURS

#include "res://scripts/office_lighting.gdshaderinc"

// The clock sends a continuous twilight fraction before night and after
// dawn. A stable floor key keeps each tenant's rooms on the same timer.
global uniform float gas_twilight;

float tenant_light(float dusk, float level, float address) {
	float start=.13+.60*level+.08*address;
	return smoothstep(start,start+.18,dusk);
}

// The main street uses real meshes for every pane, even when the wall
// starts on the next floor. Use its centre, never a fragment position.
vec4 pane_lamp(vec3 center,float tenant,float floor_key,bool office) {
	float address=room_lottery(floor(center.xz/23.));
	float bay=dot(floor(center.xz),vec2(1.));
	float power=suite_power(bay,tenant,floor_key,address,office);
	return vec4(suite_lamps(tenant,floor_key,address,office),power);
}

// Shape a small cone of warm light above a fixture. The luminance
// gradient survives below the resolution needed for room geometry.
float ceiling_wash(vec2 uv,float seed,float aa){
	vec2 at=uv-vec2(.25+.5*fract(seed*7.4),.81);
	float cove=1.-smoothstep(.028,.085+aa,abs(at.y));
	float bar=1.-smoothstep(.19,.235+aa,abs(at.x));
	return .33*cove*bar+.31*max(.0,1.-3.6*dot(at,at));
}

// The non-ray-traced renderer still shows a moving ribbon of opposite
// windows. World position and reflection ray keep both sides coherent.
vec3 opposite_windows(vec3 pos_m,vec3 ray,vec3 normal,float blur) {
	float grazing=1./max(.34,abs(dot(normal,ray)));
	vec3 opposite=pos_m+ray*(20.*grazing);
	vec2 id=vec2(abs(normal.x)>.5?opposite.z:opposite.x,opposite.y);
	vec2 p=id/vec2(2.48,3.07);
	float tenant=room_lottery(floor(p));
	float high=room_lottery(vec2(floor(p.x*.125),4.74));
	float occupied=step(.64,tenant)*smoothstep(.28,1.,p.y)*(1.-smoothstep(6.+high*15.,7.+high*15.,p.y));
	vec2 cell=abs(fract(p)-.5);
	float edge=max(cell.x,cell.y);
	float opening=1.-smoothstep(.26-blur,.34+blur,edge);
	vec3 lamp=mix(vec3(.46,.77,1.),vec3(1.,.714,.36),step(.81,tenant));
	return art_color(lamp)*(.12+.28*tenant)*occupied*opening*(1.-smoothstep(.055,.17,blur));
}
#endif
