// xy centre, zw heading. A zero heading disables the effect. Vessels
// remain in the distance after both the disturbance and mirror fade.
uniform vec4 skiff=vec4(0.);
uniform vec4 ferry=vec4(0.);
uniform vec3 skiff_paint=vec3(0.);
uniform vec3 ferry_paint=vec3(0.);

float shipping_range(vec4 vessel,vec2 eye) {
	if(dot(vessel.zw,vessel.zw)<.5)return 0.;
	return 1.-smoothstep(166.,244.,length(vessel.xy-eye));
}

vec3 bow_wave(vec2 p,vec4 vessel,bool large,float bubbles,float noise,out float shade) {
	vec2 d=p-vessel.xy;
	shade=0.;
	if(dot(d,d)>78.*78.)return vec3(0.);
	vec2 side=vec2(-vessel.w,vessel.z);
	float keel=large?10.8:6.5;
	float width=large?2.88:1.94;
	float along=dot(d,vessel.zw);
	float across=dot(d,side);
	float aft=keel-along;
	float lateral=abs(across);
	float transom=aft-2.*keel;
	float slip=(bubbles-.5)*.66+(noise-.5)*.91;
	shade=(1.-smoothstep(keel-.5,keel+2.1,abs(along)))*(1.-smoothstep(width-.32,width+1.85,lateral));
	if(aft<-.4)return vec3(0.);
	// Diverging bow fronts, weaker following ripples and a second
	// front originating at the stern. Break up the edges with foam.
	float u=lateral-.343*aft+slip*(.3+.037*aft);
	float v=lateral-width*.91-.267*transom+slip*(.5+.03*transom);
	float life=smoothstep(-.4,2.4,aft)*(1.-smoothstep(13.,large?56.:47.,aft));
	float tail=smoothstep(-2.,1.,transom)*(1.-smoothstep(7.,58.,transom));
	float bow=exp(-abs(u)*1.24)*life;
	float roll=exp(-abs(u+2.6)*.62)*life;
	float stern=exp(-abs(v)*1.67)*tail;
	float jets=abs(lateral-.39*width)+slip*(.47+.019*transom);
	float wash=(1.-smoothstep(.24,1.12+max(0.,transom)*.095,jets))*tail;
	// Break the paired propeller trails into rolling, direction-dependent
	// turbulence. Follow the same clock as the hull even during a pause.
	float t=tide_clock(TIME);
	float run=max(0.,transom);
	float churn=cos((large?1.81:2.36)*run-5.6*t+noise*3.+across*1.83);
	float prop=wash*(.65+.21*churn+.28*(bubbles-.46));
	float diverge=large?.25:.315;
	float distance_astern=run+(noise-.5)*1.87;
	float trim=lateral-width-distance_astern*diverge;
	float foam_line=cos(2.78*trim+.25*churn+noise*2.46);
	float train=exp(-abs(trim+1.85)*.38)*tail*smoothstep(1.2,6.,run);
	float plume=sin((large?1.4:1.08)*distance_astern-.89*t+.77*abs(across))*wash;
	vec2 outward=side*sign(across)+vessel.zw*.343;
	vec2 slope=outward*(bow*.31+stern*.24+roll*cos(u*3.)*.119);
	slope+=(side*(noise-.5)+vessel.zw*(bubbles-.54))*wash*.31;
	slope+=outward*(.154*train*foam_line)+vessel.zw*.108*plume;
	float white=(bow+.58*stern+.18*roll+.63*prop+.24*train*max(0.,foam_line))
		*(.19+.78*bubbles+.29*noise);
	return vec3(slope,white);
}

// A small set of oriented volumes captures the hull, cabin and bridge,
// including portions outside the screen. Return coverage in alpha.
vec4 boat_mirror(vec3 origin,vec3 ray,vec4 vessel,bool large,vec3 paint,float daylight) {
	vec2 d=origin.xz-vessel.xy;
	if(ray.y<.004 || dot(d,d)>55.*55. || dot(ray.xz,d)>11.)return vec4(0.);
	vec2 side=vec2(-vessel.w,vessel.z);
	vec3 o=vec3(dot(d,vessel.zw),origin.y,dot(d,side));
	vec3 r=vec3(dot(ray.xz,vessel.zw),ray.y,dot(ray.xz,side));
	vec3 inv=mix(vec3(-1.),vec3(1.),greaterThanEqual(r,vec3(0.)))/max(abs(r),vec3(.0001));
	float closest=54.;
	vec3 ink=vec3(0.);
	for(int i=0;i<3;i++){
		if(i==2 && !large)break;
		vec3 mid=large?vec3(-.51,.78,0.):vec3(-.34,.52,0.);
		vec3 radius=large?vec3(10.,1.12,2.56):vec3(6.,.85,1.69);
		if(i==1){
			mid=large?vec3(-1.45,3.,0.):vec3(-.81,2.08,0.);
			radius=large?vec3(8.06,1.17,2.33):vec3(3.91,.82,1.24);
		} else if(i==2){
			mid=vec3(2.39,5.13,0.);
			radius=vec3(4.,1.04,1.92);
		}
		vec3 a=(mid-radius-o)*inv;
		vec3 b=(mid+radius-o)*inv;
		vec3 lo=min(a,b);
		vec3 hi=max(a,b);
		float entry=max(.0,max(lo.x,max(lo.y,lo.z)));
		if(entry>=closest || entry>=min(hi.x,min(hi.y,hi.z)))continue;
		closest=entry;
		vec3 hit=(o+r*entry-mid)/radius;
		float level=(hit.y+1.)*.5;
		float light=.086+.77*daylight;
		vec3 white=art_color(vec3(.94,.93,.85))*light;
		if(i==0){
			ink=mix(art_color(paint)*light,white,step(.61,level)*.91);
			ink*=.24+.76*smoothstep(.06,.35,level);
		}else{
			float window=step(.31,level)*step(level,.94)*step(.085,fract((hit.x+hit.z*.39)*(large?6.:2.5)));
			ink=mix(white,mix(vec3(1.,.48,.126)*.91,art_color(vec3(.135,.277,.35)),daylight),window);
		}
	}
	return vec4(ink,1.-smoothstep(25.,54.,closest));
}
