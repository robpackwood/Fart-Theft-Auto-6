shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

// A short, backlit bank of rolling gas for the title photograph.
// Integrate density in stage space, so it keeps volume in cross-light.
uniform sampler2D lattice:filter_linear, repeat_enable;
uniform float seed = 0.;
uniform float phase = 0.;
uniform float billow = 1.;
uniform vec4 plume:source_color=vec4(.667,.968,.086,1.);
uniform vec4 edges:source_color=vec4(.953,1.,.43,1.);
uniform vec4 core:source_color=vec4( .179,.416,.048,1.);

float noise3(vec3 p){
	vec3 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 xy=i.xy+vec2(53.,97.)*i.z+f.xy;
	vec2 sample_pair=textureLod(lattice,(xy+.5)/256.,.0).rg;
	return mix(sample_pair.x,sample_pair.y,f.z);
}

float field(vec3 p){
	vec3 q=p*17.+vec3(seed-phase*1.2,-phase*1.4,seed*3.);
	float d=noise3(q)*.53;
	q=vec3(q.x+q.y,q.z-q.x,q.y+q.z*.21)*1.68;
	d+=noise3(q)*.28;
	q=vec3(q.x+q.z,q.y-q.x,q.z-q.y*.72)*1.69;
	d+=noise3(q)*.126;
	d+=noise3(q*2.73)*.064;
	return d-.5;
}

float capsule(vec3 p,vec3 a,vec3 b,float r0,float r1){
	vec3 axis=b-a;
	float t=clamp(dot(p-a,axis)/dot(axis,axis),0.,1.);
	return length(p-a-axis*t)-mix(r0,r1,t);
}
float bulge(float a,float b,float w){
	float t=clamp(.5+.5*(b-a)/w,0.,1.);
	return mix(b,a,t)-w*t*(1.-t);
}
float volume(vec3 p){
	float tip=smoothstep(.0,.54,p.x);
	float curl=.035*sin(8.1*p.x+seed)-.03*sin(8.1*p.x+seed-phase);
	p.y-=tip*curl;
	float swell=.84+.2*billow;
	float trail=capsule(p,vec3(.0,.0,.0),vec3(.25,-.055,.031),.009,.024);
	float d=capsule(p,vec3(.219,-.061,.026),vec3(.413,-.025,.0),.021,.055*swell);
	d=bulge(d,trail,.029);
	d=bulge(d,length(p-vec3(.47,.006,.026))-.088*swell,.022);
	d=bulge(d,length(p-vec3(.58,.072,-.005))-.119*swell,.031);
	d=bulge(d,length(p-vec3(.703,.203,.037))-.152*swell,.029);
	d=bulge(d,length(p-vec3(.532,.229,-.013))-.081*swell,.021);
	d=bulge(d,length(p-vec3(.353,.108,.003))-.036*swell,.021);
	d=bulge(d,length(p-vec3(.775,.353,.01))-.088*swell,.035);
	d=bulge(d,length(p-vec3(.649,-.044,.042))-.069*swell,.017);
	d=bulge(d,length(p-vec3(.396,.03,-.025))-.04,.012);
	d=bulge(d,length(p-vec3(.522,.111,-.109))-.063*swell,.033);
	d=bulge(d,length(p-vec3(.849,.17,-.066))-.069*swell,.022);
	d=bulge(d,length(p-vec3(.722,.358,-.087))-.043*swell,.016);
	return d;
}
float cloud(vec3 p){
	float k=smoothstep(.028,.48,p.x);
	float d=volume(p);
	if(d>.106)return 0.;
	float w=.002+.013*k;
	return 1.-smoothstep(-w,w,d+field(p)*(.004+.086*k));
}
void fragment(){
	vec2 uv=vec2(UV.x,1.-UV.y);
	vec2 p=uv*vec2(1.17,.89)-vec2(.072,.278);
	float jitter=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))));
	vec3 rgb=vec3(.0);
	float transmit=1.;
	float k=smoothstep(.0,.324,p.x);
	for(int j=0;j<35;j++) {
		vec3 at=vec3(p,(float(j)+jitter)*.0147-.257);
		float density=cloud(at);
		if(density>.012){
			float sun=cloud(at+vec3(-.027,.042,-.014));
			float upper=1.-sun;
			float scatter=clamp(.088+.546*upper+.152*density+.89*(.107-at.z),.0,1.);
			vec3 color=mix(core.rgb,plume.rgb,scatter);
			color=mix(color,edges.rgb,(.024+.57*(1.-k)+.72*upper*upper)*(.93-.193*density));
			float opacity=1.-exp(-density*mix(1.43,.479,k));
			rgb+=transmit*opacity*color;
			transmit*=1.-opacity;
			if(transmit<.013)break;
		}
	}
	float a=1.-transmit;
	ALBEDO=rgb/max(a,.001);
	ALPHA=a*(1.-smoothstep(.91,1.075,p.x))*(1.-smoothstep(.48,.596,p.y));
}
