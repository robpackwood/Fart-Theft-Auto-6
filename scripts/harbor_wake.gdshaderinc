// xy centre, zw heading. A zero heading disables the effect. Vessels
// remain in the distance after both the disturbance and mirror fade.
uniform vec4 skiff=vec4(0.);
uniform vec4 ferry=vec4(0.);
uniform vec3 skiff_paint=vec3(0.);
uniform vec3 ferry_paint=vec3(0.);
uniform sampler3D hulls : filter_linear, repeat_disable;
varying flat vec3 ferry_trim;
varying flat vec3 skiff_trim;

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

// Pass the boat's rigid attitude to the fragment stage. Reusing the
// pose function keeps the reflections attached as the vessel heels.
vec3 ship_attitude(vec4 vessel,int kind,float t,vec2 eye){
	if(shipping_range(vessel,eye)<=.0)return vec3(.0);
	vec3 x=vec3(vessel.z,.0,vessel.w);
	vec3 z=vec3(-vessel.w,.0,vessel.z);
	mat4 model=mat4(vec4(x,.0),vec4(.0,1.,.0,.0),vec4(z,.0),vec4(vessel.x,.0,vessel.y,1.));
	float lift;
	mat3 pose=boat_pose(model,kind,t,1.,lift);
	return vec3(pose[0].y/pose[0].x,-pose[1].z/pose[1].y,lift);
}

// Two unsigned distance fields of the evaluated Blender ships, including
// hull flare, sloping front glass, passenger deck, running lights and mast.
vec4 boat_mirror(vec3 origin,vec3 ray,vec4 vessel,bool large,vec3 paint,float daylight,vec3 trim) {
	vec2 d=origin.xz-vessel.xy;
	if(ray.y<.003 || dot(d,d)>55.*55. || dot(ray.xz,d)>11.)return vec4(0.);
	vec2 side=vec2(-vessel.w,vessel.z);
	vec3 x=normalize(vec3(1.,trim.x,.0));
	vec3 y=normalize(vec3(-trim.x,1.,-trim.y));
	mat3 deck=mat3(x,y,cross(x,y));
	vec3 o=vec3(dot(d,vessel.zw),origin.y-trim.z,dot(d,side))*deck;
	vec3 r=vec3(dot(ray.xz,vessel.zw),ray.y,dot(ray.xz,side))*deck;
	vec3 inv=mix(vec3(-1.),vec3(1.),greaterThanEqual(r,vec3(0.)))/max(abs(r),vec3(.0001));
	vec3 bound=large?vec3(11.05,8.86,3.21):vec3(7.16,5.79,2.28);
	vec3 front=(vec3(-bound.x,-.42,-bound.z)-o)*inv;
	vec3 back=(bound-o)*inv;
	vec3 entry=min(front,back),leave=max(front,back);
	float t=max(.02,max(entry.x,max(entry.y,entry.z)));
	float end_t=min(54.,min(leave.x,min(leave.y,leave.z)));
	if(t>=end_t)return vec4(.0);
	float cell=large?.12:.08;
	for(int j=0;j<27;j++){
		vec3 p=o+r*t;
		vec3 uv=clamp(p/cell+vec3(96.,12.,30.),vec3(.501),vec3(191.499,87.499,59.499));
		uv.x+=large?192.:.0;
		vec4 field=textureLod(hulls,uv/vec3(384.,88.,60.),0.);
		float distance_to_ship=field.r*2.;
		if(distance_to_ship<cell*.727){
			vec3 dye=art_color(paint*field.g+vec3(field.b));
			vec3 ink=dye*(.094+.783*daylight);
			float lamp=smoothstep(.17,.725,field.a);
			vec3 lit=mix(art_color(vec3(1.,.649,.348))*.91,art_color(vec3(.19,.281,.389)),daylight);
			ink+=lit*lamp;
			ink*=.39+.61*smoothstep(.04,.412,p.y);
			return vec4(ink,1.-smoothstep(25.,54.,t));
		}
		t+=max(cell*.84,distance_to_ship-.23*cell);
		if(t>=end_t)break;
	}
	return vec4(.0);
}
