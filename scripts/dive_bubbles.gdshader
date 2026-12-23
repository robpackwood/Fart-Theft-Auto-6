shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled,blend_add;
global uniform float gas_tide_time;
uniform vec3 swimmer;
uniform vec2 axis;
uniform float jet;
varying vec3 tone;
varying float alpha;
void vertex(){
	vec4 k=INSTANCE_CUSTOM;
	float t=gas_tide_time;
	float step_n=floor(k.w*2.);
	vec2 side=vec2(-axis.y,axis.x);
	vec3 center=swimmer;
	float diameter;
	tone=vec3(.482,.873,.923);
	if(step_n<.5){
		float p=fract(k.x+t*(.573+.562*k.y));
		float angle=p*4.96+k.z*6.283;
		center.xz-=axis*(.284+p*(3.431+jet*1.3));
		center.xz+=(.107+p*.798)*sin(angle)*side;
		center.y+=.112+(.201+p)*cos(angle)*.321+(1.69+1.392*k.y)*p*p;
		diameter=(.016+.062*pow(k.y,2.))*min(1.,p*32.)*(1.+.38*jet);
		tone=mix(tone,vec3(.83,.986,.319),jet*.844);
		alpha=(1.-smoothstep(.37,.821,p))*(.49+.49*k.z);
	}else{
		// Suspended motes stay fixed in water as we swim past.
		center+=mod((k.xyz-.5)*vec3(16.,7.,16.)-center+vec3(8.,3.5+.083*t,8.),vec3(16.,7.,16.))-vec3(8.,3.5,8.);
		diameter=.012+.024*k.y;
		alpha=.271+.32*sin(63.*k.w+.692*t);
	}
	vec3 eye=(VIEW_MATRIX*vec4(center,1.)).xyz;
	eye.xy+=VERTEX.xy*diameter;
	alpha*=smoothstep(.319,1.144,-eye.z)*(1.-smoothstep(4.3,9.,-eye.z));
	POSITION=PROJECTION_MATRIX*vec4(eye,1.);
}
void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	float shell=smoothstep(.483,.757,r)*(1.-smoothstep(.776,1.,r));
	float flare=1.-smoothstep(.042,.362,length(p+vec2(.31,.37)));
	ALBEDO=tone;
	ALPHA=clamp((.161+.72*shell+.912*flare)*(1.-smoothstep(.88,1.,r))*alpha,.0,1.);
}
