// Restrict the reflected lamp to the rough road surface below each lens.
float road_light(vec3 point,vec3 delta,vec3 normal,vec3 sight,vec3 outwards,
		float outward,float side,float along,vec4 reach,float water,vec2 dx,vec2 dy){
	// Diffuse spill is independent of eye position. It remains faintly
	// visible on a dry street below a bright stop lamp.
	float lateral=dot(delta,cross(normal,outwards));
	float dip=outward-.67;
	float wash=exp(-3.1*lateral*lateral-1.43*dip*dip)*(.025+.061*water);
	float sheen=.0;
	if(reach.w>.0001 && abs(side)<1.28 && abs(along)<reach.y*1.6){
		vec2 p=point.xz;
		float footprint=max(length(dx),length(dy));
		vec2 centre=mod(p+11.5,23.)-11.5;
		bool ns=abs(centre.x)<abs(centre.y);
		vec2 lane=ns?vec2(centre.x,p.y):vec2(centre.y,p.x);
		float mask=smoothstep(3.44,5.13,max(abs(centre.x),abs(centre.y)));
		float track=mask*wheel_wear(lane,.0,1.-smoothstep(.034,.18,footprint)).r;
		float verge=smoothstep(2.84,4.5,abs(lane.x));
		vec4 stone=road_stone(p,dx,dy);
		float basin=basin_water(p,ground_drift(p),track,verge,stone.z,footprint,water);
		vec3 wave=water_rings(p,footprint,basin*water);

		// Keep fine facets tied to the Blender chip bed. Fade them as
		// the pixel footprint grows. Far streaks stay still at speed.
		float grit=1.-smoothstep(.006,.041,footprint);
		float small=mix(.5,mineral_field(p*52.6),grit);
		float chips=mix(.5,mineral_field(p*23.1),1.-smoothstep(.021,.087,footprint));
		float crest=small*.74+chips*.26+.46*stone.r-.29*stone.g;
		float warp=(chips-.5)*.086+(crest-.5)*.105+wave.x*.096;
		float x=(side+warp)/reach.z;
		float z=along/reach.y+(chips-.5)*.092+.16*wave.y;
		float focal=exp(-3.3*x*x-6.1*z*z);
		float skirt=exp(-.68*x*x-2.65*z*z);
		float ripple=smoothstep(.074,.911,crest)*(.857+.38*basin);
		sheen=reach.w*ripple*(1.24*focal+.298*skirt)*(1.+.326*wave.z);
	}
	return wash+sheen;
}
