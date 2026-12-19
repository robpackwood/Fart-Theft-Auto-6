shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
#include "res://scripts/palette.gdshaderinc"
global uniform vec4 gas_sun;
uniform sampler2D water_detail: repeat_enable,filter_linear_mipmap;
uniform vec3 strike; // time since first surface contact, energy, travel
varying float density;
varying float noise_start;
varying float mist;
varying float height;
void vertex(){
	vec4 seed=INSTANCE_CUSTOM;
	float angle=seed.x*TAU;
	float f=strike.y;
	float delay=.55*pow(seed.z,1.74);
	float t=strike.x-delay;
	mist=step(.73,seed.w);
	float side=sin(angle);
	float end=cos(angle);
	// Particles spill from two moving shoulders on the bow wave.
	float forward_bias=strike.z*(1.-1./(1.+delay*2.65));
	vec3 root=vec3(.98*side,-.09,-1.69*end-forward_bias);
	vec3 velocity=vec3((1.3+3.8*seed.y)*side,(1.7+5.4*seed.y)*(1.-.38*delay),-1.5-3.*end);
	velocity*=sqrt(f);
	vec3 centre=root+velocity*t;
	centre.y-=t*t*5.9;
	height=centre.y;
	float radius=mix(.009+.033*seed.w,.16+.32*seed.y,mist)*sqrt(f);
	vec3 v=(MODELVIEW_MATRIX*vec4(centre,1.)).xyz;
	vec3 dir=normalize(mat3(MODELVIEW_MATRIX)*(velocity-vec3(0.,11.8*t,0.)));
	v.xy+=VERTEX.xy*radius+dir.xy*VERTEX.y*(1.-mist)*.071;
	VERTEX=v;
	POSITION=PROJECTION_MATRIX*vec4(v,1.);
	density=smoothstep(-.02,.05,t)*(1.-smoothstep(.44,1.21,t))*smoothstep(-.24,.08,height);
	noise_start=seed.x*6.7+seed.z*4.;
}
void fragment(){
	vec2 uv=UV-.5;
	float l=dot(uv,uv)*4.;
	float field=texture(water_detail,uv*.7+noise_start+vec2(0.,strike.x*.36)).b;
	float wet=clamp(.74+field*2.-smoothstep(.04,.91,l),0.,1.);
	float fine=pow(max(1.-l,0.),1.65);
	float a=mix(.8*(1.-smoothstep(.36,1.,l)),fine*(.11+field*.91),mist);
	ALBEDO=art_color(mix(vec3(.27,.48,.65),vec3(.97,1.,1.),.54+.43*gas_sun.w)*(.76+.26*wet+.13*smoothstep(.2,1.,height)));
	ALPHA=a*density;
}
