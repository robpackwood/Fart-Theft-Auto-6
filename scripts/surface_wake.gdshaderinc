// Shared by the estuary and open water. One local disturbance is active
// while the player car is going under. Coordinates are metres and seconds.
uniform vec4 water_strike = vec4(0.0);
uniform vec4 water_drift = vec4(0.0);
uniform vec4 water_vehicle = vec4(0.0);
uniform vec4 water_hull = vec4(0.0);
uniform vec4 water_tint = vec4(0.0);

float rip_height(vec2 p){
	if (water_strike.w<=0.0 || water_strike.z<0.0) return 0.0;
	vec2 d=p-water_strike.xy;
	float t=water_strike.z;
	float u=length(d)-t*3.35;
	float v=length(p-water_vehicle.xz)-1.44;
	float packet=sin(3.7*u)*exp(-.42*abs(u));
	float heave=sin(5.6*v-t*6.3)*exp(-.84*abs(v));
	return water_strike.w*(.22*packet+.14*heave)*exp(-t*.63);
}

// xy slope, z aeration. Two divergent bow fronts, entrained air down
// the centreline, and a train of slower waves after the leading front.
vec3 broken_water(vec2 p,float bubbles){
	if(water_strike.w<=0.0 || water_strike.z<0.0)return vec3(0.0);
	vec2 d=p-water_strike.xy;
	float t=water_strike.z;
	float r=length(d);
	vec2 axis=water_drift.xy;
	float along=dot(d,axis);
	float across=dot(d,vec2(axis.y,-axis.x));
	float u=r-t*3.35+.19*bubbles;
	float p1=sin(3.7*u);
	float front=exp(-.49*abs(u));
	float ring=front*max(0.0,p1+.5*bubbles);
	float moved=max(0.0,water_drift.z-along);
	float lines=abs(across)-1.04-.31*moved;
	float length_fade=smoothstep(-1.35,.42,along)*(1.0-smoothstep(water_drift.z,water_drift.z+2.,along));
	float v=exp(-abs(lines+.22*bubbles)*1.77)*length_fade;
	float whorl=1.0-smoothstep(1.4,3.1,length(water_vehicle.xz-p)+bubbles*.47);
	float trail=length_fade*exp(-.75*abs(across))*.51;
	float strength=water_strike.w*(1.0-smoothstep(1.34,3.85,t));
	vec2 normal=d/max(.1,r)*cos(3.7*u)*front*.36;
	normal+=vec2(axis.y,-axis.x)*sign(across)*v*.26;
	return vec3(normal*strength,clamp((ring*.9+whorl+v+trail)*strength*(.45+.86*bubbles),0.0,1.0));
}

// Intersect a reflected ray with two oriented volumes of the actual driven
// vehicle. This keeps a reflection even when the camera points past the car.
vec3 mirror_car(vec3 origin,vec3 ray,vec3 back,float sun){
	if(water_vehicle.w<.5 || distance(water_vehicle.xyz,origin)>25.0 || ray.y<.01)return back;
	vec2 axis=water_hull.xy/max(.01,length(water_hull.xy));
	vec2 along=vec2(-axis.y,axis.x);
	vec3 d=origin-water_vehicle.xyz;
	vec3 o=vec3(dot(d.xz,axis),d.y,dot(d.xz,along));
	vec3 r=vec3(dot(ray.xz,axis),ray.y,dot(ray.xz,along));
	vec3 inverse_r=mix(vec3(-1.0),vec3(1.0),greaterThanEqual(r,vec3(0.0)))/max(abs(r),vec3(.0001));
	float nearest=25.;
	vec3 surface=back;
	for(int i=0;i<2;i++){
		vec3 mid=i==0?vec3(0.,.55,0.):vec3(0.,1.02,.1);
		vec3 half_size=i==0?vec3(.95,.38,water_hull.z):vec3(.75,water_hull.w-.99,water_hull.z*.51);
		vec3 a=(mid-half_size-o)*inverse_r;
		vec3 b=(mid+half_size-o)*inverse_r;
		vec3 lo=min(a,b);
		vec3 hi=max(a,b);
		float near_m=max(.0,max(lo.x,max(lo.y,lo.z)));
		if(near_m>=nearest || near_m>=min(hi.x,min(hi.y,hi.z)))continue;
		vec3 hit=o+r*near_m;
		nearest=near_m;
		float lamp=step(.46,abs(hit.x))*step(.57,hit.y)*step(abs(hit.y-.72),.13)*step(water_hull.z-.18,abs(hit.z));
		vec3 paint=art_color(water_tint.rgb)*(.21+.66*sun);
		vec3 lamp_color=hit.z<0.?vec3(.93,.94,1.0):vec3(1.0,.04,.025);
		surface=i==1?art_color(vec3(.05,.095,.14))+back*.15:mix(paint,lamp_color,lamp);
		surface*=mix(.21,1.,smoothstep(.15,.56,hit.y));
	}
	return mix(surface,back,smoothstep(11.,25.,nearest));
}
