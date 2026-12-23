// Hairstyles belong to a resident ID. Keep the same silhouette and
// the same pigment field when the nearby strokes retire at distance.
uniform int beard_shape=0; // shadow, short box, goatee, moustache, full
uniform float beard_length=.0;
uniform float recession=.0;
uniform float cut_lift=.0;

float beard_region(vec3 p){
	float x=abs(p.x);
	float y=p.y;
	float z=p.z;
	float lip=1.-smoothstep(.83,1.24,length(vec2(x/.022,(y-.0385)/.011)));
	float arch=.0551-.018*smoothstep(.002,.038,x);
	float bend=.0032+.0051*smoothstep(.0,.013,x);
	float moustache=exp(-pow(abs(y-arch)/bend,2.));
	moustache*=smoothstep(.070,.098,z)*(1.-smoothstep(.018,.033,x));
	moustache*=.55+.38*smoothstep(.001,.008,x);
	float side=smoothstep(.051,.067,x)*smoothstep(.009,.029,z)*(1.-smoothstep(.042,.066,z));
	side*=smoothstep(.026,.062,y)*(1.-smoothstep(.098,.128,y));
	float line=.031+.042*pow(x/.069,2.);
	line+=nuance.y*.006-.007*exp(-pow(abs(x-.012)*119.,2.));
	float jaw=1.-smoothstep(line-.012,line+.013,y);
	float link=exp(-pow(abs(x-.024-.26*(.038-y))*115.,2.));
	jaw=max(jaw,link*smoothstep(.078,.102,z)*smoothstep(.009,.031,y)*(1.-smoothstep(.042,.053,y))*.69);
	jaw*=smoothstep(.019,.041,z)*smoothstep(-.015,.004,y);
	jaw*=smoothstep(.0,.014,y)+smoothstep(.057,.075,z)*(1.-smoothstep(.0,.014,y));
	jaw*=1.-smoothstep(.069,.076,x);
	float chin=1.-smoothstep(.014,.041,x+.46*(.019-y));
	// Short growth under the chin. Feather out through the cheeks
	// instead of carrying a barbered line up to the sideburns.
	if(lead_id==1){
		float tip=1.-smoothstep(.019,.058,x);
		float low=1.-smoothstep(.014,.059,y);
		jaw*=.18+.48*low+.34*tip;
		side*=.27;
	}
	float shape=max(jaw,side);
	if(beard_shape==2)shape=jaw*chin;
	if(beard_shape==3)shape=.0;
	return max(moustache,shape)*(1.-lip);
}

vec3 beard_ink(vec3 shade,float fleck){
	float salt=clamp(silver*.59+age*.086,0.,1.);
	float grey=smoothstep(1.-salt-.07,1.-salt+.07,fleck)*smoothstep(.006,.097,salt);
	return mix(shade*vec3(.897,.843,.838),art_color(vec3(.472,.401,.357)),.527*grey);
}

void grow_beard(vec3 p,vec3 normal,vec2 uv,float seed,float range,inout vec3 at){
	float t=uv.y;
	float zone=beard_region(p);
	float x=abs(p.x);
	float upper=smoothstep(.039,.046,p.y)*(1.-smoothstep(.02,.031,x));
	float extent=mix(beard_length,min(.0052,beard_length),upper);
	extent*=.32+.72*seed;
	float depth=zone*extent*(1.-smoothstep(3.35,5.78,range));
	float slope=sign(p.x)*mix(.22,.89,upper)+.89*fract(seed*21.79)-.445;
	vec3 tangent=normalize(vec3(slope,-1.,-.15)+normal*.553);
	// Keep the tips clear of the vermilion and taper toward each ear.
	float curl=1.-smoothstep(.013,.026,x);
	at+=t*tangent*depth+normal*t*(depth*.227+.00049);
	at.y+=.00072*t*upper*curl*zone;
}
