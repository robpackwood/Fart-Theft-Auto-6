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

uniform sampler2DArray ship_wake : repeat_disable, filter_linear_mipmap;
uniform vec4 skiff_path[9];
uniform vec4 ferry_path[9];

vec4 bow_wave(vec2 p,vec4 vessel,bool large,float bubbles,float noise,out float shade) {
	vec2 d=p-vessel.xy;
	shade=0.;
	if(dot(d,d)>83.*83.)return vec4(0.);
	vec2 forward=vessel.zw;
	vec2 side=vec2(-forward.y,forward.x);
	float keel=large?10.8:6.5;
	float width=large?2.88:1.94;
	float along=dot(d,forward);
	float across=dot(d,side);
	if(along>18.)return vec4(0.);
	float bow=clamp(.5+.5*along/keel,.0,1.);
	float edge=width*(1.-.509*pow(bow,4.7)-.414*pow(bow,10.4)-.071*pow(abs(2.*bow-1.),3.));
	shade=(1.-smoothstep(keel-.5,keel+1.47,abs(along)))*(1.-smoothstep(edge-.18,edge+1.24,abs(across)));
	// Bend the departing wave onto the track already travelled. Settle
	// into the curve just astern so the propeller roots stay attached.
	if(along<-keel){
		float old=min(7.999,-along*.1);
		int i=int(old);
		vec4 a=large?ferry_path[i]:skiff_path[i];
		vec4 b=large?ferry_path[i+1]:skiff_path[i+1];
		vec4 pose=mix(a,b,fract(old));
		if(dot(pose.zw,pose.zw)>.5){
			float blend=smoothstep(keel,keel+13.,-along);
			forward=normalize(mix(forward,pose.zw,blend));
			side=vec2(-forward.y,forward.x);
			across=mix(across,dot(p-pose.xy,side),blend);
			along=mix(along,dot(p-pose.xy,forward)-old*10.,blend);
		}
	}
	if(abs(across)>28. || along<-78.)return vec4(.0);
	float aft=max(.0,-along-keel);
	float t=tide_clock(TIME);
	float rate=large?6.85:10.4;
	float churn=noise-.46;
	float slip=(bubbles-.53)*.63+.88*churn;
	float age=aft/rate;
	float rot=cos(2.77*across+.54*aft-2.31*t+3.1*churn);
	vec2 flow=vec2(along+.76*slip,across+(.19+min(age,6.)*.133)*(slip+.29*rot));
	vec2 uv=(flow+vec2(78.,28.))/vec2(96.,56.);
	vec4 belt=texture(ship_wake,vec3(uv,large?1.:.0));
	vec2 slope=(forward*(belt.x-.50196)+side*(belt.y-.50196))*.875;
	// A pair of vortices starts below the counter and merges into the
	// aerated return flow. Break the wash up against the smaller swells.
	float screw=abs(abs(across)-width*.521+.26*rot+.24*slip);
	float wash=exp(-screw/(.421+.054*aft))*smoothstep(-1.03,.563,-along-keel)*(1.-smoothstep(.2,4.6,age));
	float stream=.54+.46*sin(2.57*across+1.74*along+t*rate*1.74+4.8*slip);
	float air=belt.a*(.49+.32*stream+.154*rot);
	float friction=exp(-abs(abs(across)-edge)*2.81)*(1.-smoothstep(.77,1.022,abs(along)/keel));
	float crest=clamp(.69*smoothstep(.047,.815,belt.z)+.39*friction,.0,1.);
	slope+=(side*slip+forward*(stream-.43))*(.086*air+.273*wash+.091*crest);
	float lacing=smoothstep(.435,1.047,.18+.72*bubbles+.32*noise+.14*rot);
	float froth=(.19*air*lacing+.72*crest+.68*wash)*clamp(.18+.67*bubbles+.53*noise,.0,1.24);
	return vec4(slope,froth,air+.29*wash);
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
