// Stable keys come from the facade, never from the camera. Evening
// activity groups office bays together and leaves apartments independent.
// The phase repeats over Godot's default shader clock period.
#ifndef AFTER_HOURS
#define AFTER_HOURS

vec3 suite_lamps(float tenant, float floor_key, float building, bool office) {
	float group = fract(9.71*floor_key+building);
	float warm = office ? mix(group,tenant,.25) : fract(tenant*9.84+group*.26);
	vec3 incandescent = mix(vec3(1.,.56,.278),vec3(1.,.83,.619),fract(tenant*21.33));
	vec3 neutral = mix(vec3(.585,.83,1.),vec3(.95,1.,.92),fract(group*5.81+tenant*.65));
	vec3 color = mix(incandescent,neutral,smoothstep(office?.33:.67,office?.49:.78,warm));
	// A screen lights the occasional apartment, tinted through the curtains.
	if (!office && warm>.94) color=mix(vec3(.43,.67,1.),vec3(.86,.49,.96),building);
	return color;
}

float suite_power(float bay,float tenant,float floor_key,float building,bool office) {
	float group=fract(17.91*floor_key+.371*floor(bay*.3333)+building);
	float shift=fract(tenant*83.17+floor_key*.14);
	float occupancy=office ? .48*floor_key+.20*group+.32*tenant : .84*tenant+.16*group;
	float cut=office ? .612 : .52;
	cut+=.135*(building-.5);
	float level=step(cut,occupancy);
	if (shift<.14) {
		float phase=fract(TIME*(46./3600.)+tenant*17.+building);
		float activity=smoothstep(.005,.019,phase)*(1.-smoothstep(.63,.647,phase));
		level=mix(level,1.-level,activity);
	}
	float dimmer=mix(.53,1.08,fract(tenant*7.92+floor_key));
	return level*dimmer;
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
