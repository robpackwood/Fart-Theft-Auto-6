// All dimensions are metres. Keep the source on the same window as the
// evening schedule, so spill vanishes with the light in the room.
vec3 reveal_wash(vec2 delta,vec2 half_size,vec2 slope,vec3 stone,float power,vec3 light) {
	vec2 gap=abs(delta)-half_size;
	vec2 rim=max(vec2(0.),gap);
	// Fresnel-like grazing response in the plaster normal map. The light
	// grazes the jamb at the side, and spreads over the sill from above.
	vec2 direction=sign(delta)*rim;
	vec2 from_source=direction/max(.057,length(direction));
	float shade=clamp(1.-dot(slope,from_source)*1.54,.23,1.8);
	float radial=1./(1.+dot(rim,rim)*14.);
	float lip=1.-smoothstep(.045,.21,abs(max(gap.x,gap.y)));
	float gain=radial*(.48+.25*lip)*shade;
	return power*gain*light*(.115+.77*stone);
}

// Shielded fittings throw two pools. Broad upper wash on the masonry,
// narrower lower cone and a small halo on the housing itself.
float wall_beam(vec2 d,float spread,float reach) {
	float depth=abs(d.y);
	float width=.087+depth*spread;
	float side=abs(d.x)/width;
	float cone=(1.-smoothstep(.12,1.27,side))*(1.-smoothstep(.0,reach,depth));
	float gate=smoothstep(.057,.21,depth);
	return gate*cone/(1.+depth*.39);
}

vec3 balcony_shade(vec3 local_pos,vec3 size,float across,float width,vec4 facade,
		vec3 outward,float floor_offset,float range_m,bool office,bool warehouse) {
	// Red carries the style and one of the four outward directions.
	float kit=round(facade.r/.44);
	float dir=round((facade.r-.44*kit)/.036);
	vec2 normal=dir<.5?vec2(0.,1.):(dir<1.5?vec2(1.,0.):(dir<2.5?vec2(0.,-1.):vec2(-1.,0.)));
	if(dot(normal,outward.xz)<.9 || floor_offset>52. || range_m>274.)return vec3(0.);
	float edge=1.-smoothstep(138.,274.,range_m);
	float form=floor(facade.g*7.);
	if(form==6.)return vec3(0.);
	float high=local_pos.y+size.y*.5-.10;
	float count=round((size.y-.1)/3.08);
	float deck=floor((high-.072)/3.08)+1.;
	float y=deck*3.08+.072-high;
	float x=across*(outward.z-outward.x);
	if(office){
		if(form==1. || form==3. || (form==4. && mod(floor(high/3.08)+floor_offset,3.)==2.))return vec3(0.);
		float columns=width>9.6?2.:1.;
		float span=(width-.92)/columns;
		if(form==2. && columns>1. && x>0.)return vec3(0.);
		float dist=abs(x)-(columns-1.)*.5*span;
		float shadow=1.-smoothstep(.057,.34,abs(abs(dist)-.4777*span));
		float foot=1.-smoothstep(.0,.59,min(abs(y),abs(3.08-y)));
		float rails=1.-smoothstep(.0,.63,abs(abs(dist)-.4777*span));
		return vec3(.42*shadow+.25*foot,.0,.36*rails+.21*foot)*edge;
	}
	float first=max(1.,2.-floor_offset);
	float last=min(count-1.,12.-floor_offset);
	if(deck<first || deck>last+1.)return vec3(0.);
	// Evaluate the preceding slab too. The contact shadow runs across
	// the floor boundary even where this is the top balcony.
	float previous=step(first,deck-1.);
	float next_slab=step(deck,last);
	float under=(1.-smoothstep(.0,.92,abs(y)))*next_slab+
		(1.-smoothstep(.0,.39,3.08-y))*previous;
	if(warehouse || form==1.){
		float mask=1.-smoothstep(2.16,2.52,abs(x));
		float post=1.-smoothstep(.04,.29,abs(abs(x)-2.09));
		return vec3(.44*mask*under+.32*post*((1.-smoothstep(.33,1.29,abs(y-.27)))*next_slab+(1.-smoothstep(.0,.27,3.08-y))*previous),.0,.0)*edge;
	}
	bool full=form==0.||form==2.||form==4.;
	float column=max(.0,min(2.79,(width-5.58)*.5));
	if(full)x+=column*(form==4.?1.:(form==2.?-1.:.0));
	else x=width>8.56?abs(x)-column:x+column;
	float scale=full?min(1.16,width/5.66):1.17;
	float half_w=(full?2.39:1.44)*scale;
	float mask=1.-smoothstep(half_w-.05,half_w+.37,abs(x));
	float from_light=abs(x)-half_w+.18*scale;
	float beam=wall_beam(vec2(from_light,y-.11),.68,2.94)*smoothstep(.06,.39,y)*next_slab;
	float flavor=fract(facade.g+deck*.217);
	if(!full && width>8.56 && across*(outward.z-outward.x)>0.)flavor=1.-flavor;
	float cool=step(.585,fract(14.3*flavor));
	return vec3(mask*under*.57,beam*(1.-cool),beam*cool)*edge;
}
