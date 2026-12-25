shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, ambient_light_disabled;

global uniform vec4 gas_front;
global uniform vec4 gas_sun;
global uniform vec4 gas_air;
uniform sampler2D roofs : filter_nearest,repeat_disable;
uniform bool sheltered=false;
uniform float strength = 0.0;
uniform vec3 drift=vec3(.0);
uniform vec3 flow=vec3(.0,1.,.0);
uniform vec3 eye_velocity=vec3(.0);
varying flat vec4 brightness;
varying vec2 bead;

vec4 drop_seed(uint id){
	uvec4 q=id*uvec4(2654435761u,2246822519u,3266489917u,668265263u);
	q=(q^(q>>16u))*2246822519u;
	q=(q^(q>>13u))*3266489917u;
	return vec4((q^(q>>16u))>>8u)*(1./16777216.);
}

float open_air(vec3 p,vec3 velocity){
	ivec2 cell=ivec2(floor(p.xz/23.))+ivec2(48);
	if(any(lessThan(cell,ivec2(0)))||any(greaterThanEqual(cell,ivec2(96))))return 1.;
	vec3 header=texelFetch(roofs,cell,0).rgb;
	if(header.y<.5 || p.y>header.z)return 1.;
	float result=1.;
	for(int i=0;i<int(header.y);i++){
		int k=int(header.x)+2*i;
		ivec2 pos=ivec2(k%96,96+k/96);
		vec4 roof=texelFetch(roofs,pos,0);
		vec3 size_m=texelFetch(roofs,pos+ivec2(1,0),0).xyz;
		float below=roof.y-p.y;
		if(below< -size_m.z)continue;
		// Let wind blow under an open edge. Cap the back projection so
		// a passing gust can't sweep an entire platform clear in one frame.
		vec2 wind=velocity.xz*max(.0,below)/max(.1,-velocity.y);
		vec2 offset=p.xz-roof.xz-wind*min(1.,2.5/max(.001,length(wind)));
		offset.y-=roof.w*offset.x;
		vec2 edge=abs(offset)-size_m.xy;
		result=min(result,smoothstep(-.063,.082,max(edge.x,edge.y)));
	}
	return result;
}

void vertex(){
	float span=MODEL_MATRIX[0].x;
	vec4 r=drop_seed(uint(INSTANCE_ID)+uint(span)*65537u);
	float mass=r.w*r.w;
	// Integer terminal speeds make displacement continuous when the
	// clock wraps. Wind moves drops already in flight by integration.
	float fall=4.+floor(5.999*mass);
	vec3 factor=vec3(1.,-fall,1.);
	vec3 toward=span*(fract(r.xyz+(drift*factor-CAMERA_POSITION_WORLD)/span+.5)-.5);
	vec3 point=mat3(VIEW_MATRIX)*toward;
	float range_m=length(toward);
	float start=span<13.?smoothstep(.66,1.76,range_m):smoothstep(.18,.25,range_m/span);
	float keep=start*(1.-smoothstep(.36,.5,range_m/span));
	if(sheltered && keep>.0 && point.z<-.20){
		keep*=open_air(toward+CAMERA_POSITION_WORLD,flow*factor);
	}
	brightness=vec4(.0);
	bead=vec2(VERTEX.x*2.,VERTEX.y+.5);
	if(keep<=.0 || point.z>-.20){
		VERTEX=vec3(.0,.0,1.);
	}else{
		vec3 sight=toward/range_m;
		vec3 velocity=flow*factor-eye_velocity;
		float speed=length(velocity);
		float exposure=mix(.018,.031,r.z);
		vec3 trail=velocity*exposure;
		// Screen motion comes from the drop relative to the moving eye.
		// Looking down the fall line turns a streak back into a bead.
		vec3 lateral=cross(sight,trail);
		float across=length(lateral);
		vec3 side=across>.0001?lateral/across:INV_VIEW_MATRIX[0].xyz;
		vec3 along=cross(side,sight);
		float pixel=-2.*point.z/(VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1][1]));
		float diameter=(.0011+.0043*mass)*(.78+.22*gas_front.y);
		float width=max(1.8*pixel,diameter+pixel);
		float focus=smoothstep(.8,2.45,range_m);
		width+=.008*(1.-focus);
		float streak=max(across,width);
		VERTEX=point+mat3(VIEW_MATRIX)*(side*width*VERTEX.x+along*streak*VERTEX.y);
		float catchlight=pow(max(.0,dot(sight,gas_sun.xyz)),17.)*gas_sun.w;
		float visibility=min(1.,diameter*2.9/width);
		visibility*=min(1.,13./max(1.,speed))*(.28+.72*focus);
		float glint=.68+.65*mass+.74*catchlight+.55*gas_air.w;
		brightness=vec4(mix(vec3(.59,.72,.88),vec3(.92,.94,1.),gas_sun.w),keep*visibility*glint);
	}
}

void fragment(){
	float line=1.-smoothstep(.0,1.,abs(bead.x));
	float tip=smoothstep(.61,.93,bead.y);
	float trace=smoothstep(.0,.67,bead.y)*(1.-smoothstep(.89,1.,bead.y));
	NORMAL=vec3(.0,.0,1.);
	ALBEDO=vec3(.0);
	EMISSION=mix(brightness.rgb,vec3(.92,.963,1.),tip);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// GL clamps before transparency. Keep enough headroom to preserve
	// the difference between dark sky and passing through a light cone.
	EMISSION*=.77;
	float intensity=strength*2.14;
#else
	float intensity=strength;
#endif
	ALPHA=min(.73,line*trace*(.78+.46*tip)*brightness.a*intensity);
}

void light(){
	// Forward scatter from real headlights, signs and street lamps.
	// A tightly collimated beam is strongest when looking into it.
	if(!LIGHT_IS_DIRECTIONAL){
		float alignment=max(.0,-dot(VIEW,LIGHT));
		float lobe=alignment*alignment;
		SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*(.123+.55*lobe*lobe);
	}
}
