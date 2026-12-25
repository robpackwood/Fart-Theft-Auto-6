#ifndef GAS_STORM
#define GAS_STORM
global uniform vec4 gas_air;
global uniform vec4 gas_strike;

// The cloud dome and reflections share a single fractal channel. Broaden
// its footprint in rough materials, conserving energy in the white core.
float bolt_spark(float i) {
	return fract(sin((i+gas_strike.z)*47.151)*169.423);
}
float bolt_noise(float n) {
	return mix(bolt_spark(floor(n)),bolt_spark(1.+floor(n)),fract(n));
}
float bolt_fork(float y) {
	return dot(vec4(.122,.043,.022,.012),vec4(bolt_noise(6.4*y),bolt_noise(18.2*y),bolt_noise(47.*y),bolt_noise(112.*y))-.5);
}
vec3 strike(vec3 d,float spread) {
	vec2 axis=gas_strike.xy;
	float ahead=dot(d.xz,axis);
	float y=d.y/max(.38,ahead);
	float s=dot(d.xz,vec2(-axis.y,axis.x))/max(.38,ahead);
	vec3 cloud=vec3(.135,.225,.446)*(.45+1.86*pow(max(.0,dot(normalize(vec3(axis.x,gas_strike.w*.73,axis.y)),d)),8.));
	if (ahead>.535 && abs(s)<.414 && y<.941 && y>.013) {
		float arc=bolt_fork(y);
		float dist=abs(s-arc);
		float fade=1.-smoothstep(gas_strike.w-.136,gas_strike.w,y);
		float hot=.84*exp(-dist*65.)+1.57*(1.-smoothstep(.00065,.0028+spread,dist))*(.00345/(.00345+spread));
#ifdef CLOUD_DOME
		// Only the direct sky can resolve the quadruple fork. Compiling
		// this loop into complex car and façade shaders is very costly.
		for (int i=0;i<4;i++) {
			float t=.173+.134*float(i);
			float dy=t-y;
			if(dy>0. && dy<.235) {
				float offset=bolt_fork(t)+(mod(float(i),2.)-.5)*dy*1.41+(arc-bolt_fork(t))*.676;
				float branch=abs(s-offset);
				hot+=(1.-smoothstep(.0002,.0018+spread,branch))*(.002/(.002+spread))*(1.-smoothstep(0.,.199,dy));
			}
		}
#endif
		cloud+=vec3(.77,.862,1.)*hot*fade;
	}
	return cloud;
}

// Add sky radiance only after the ray has cleared the block.
vec3 reflected_strike(vec3 ray,float blur){
	if(gas_air.w<=.001 || ray.y<=.0)return vec3(.0);
	vec3 light=gas_air.w*strike(ray,.002+blur*.174)*smoothstep(.0,.126,ray.y);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return light*.618;
#else
	return light;
#endif
}
#endif
