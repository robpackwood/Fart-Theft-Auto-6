#ifndef OFFICE_LIGHTING
#define OFFICE_LIGHTING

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
	// The interpolated normal can miss the cardinal direction by an
	// ulp. Round before the integer address conversion.
	float side=2.+round(facade.x)+round(facade.y)*2.;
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

// The physical wall and its image across the street must agree on the
// number of window bays, even if custom data is compressed by the GPU.
float office_module(vec2 origin){
	return mix(1.58,2.61,office_key(origin,0.,83.));
}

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

#endif
