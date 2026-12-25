shader_type spatial;
render_mode depth_draw_never, cull_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"

uniform sampler2DArray bed : filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec4 flow;
varying vec3 point;
varying vec2 st;
varying float level;
varying flat float seed;

float pool_depth(vec4 field){
	// Water depth in millimetres, measured above the running surface.
	float mm=22.5*flow.y-32.*field.b;
	return mm-10.*smoothstep(.57,.84,flow.y)*field.a;
}

void vertex(){
	st=VERTEX.xz/vec2(1.2,12.)+.5;
	vec4 field=textureLod(bed,vec3(st,.0),.0);
	seed=fract(dot(floor(MODEL_MATRIX[3].xz/23.),vec2(.723,.417)));
	// Leave the cut through the narrow openings to the fragment stage.
	// The coarse displacement grid must not slice diagonally through a bar.
	level=22.5*flow.y-32.*field.b;
	VERTEX.y=max(.001,level*.001);
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

// Blend two half-period streaks. The incoming noise has zero weight at
// its phase wrap. A stationary droplet never runs backwards up the curb.
vec4 drift(vec2 p,vec2 dir,float time){
	float t=fract(time);
	vec2 uv=p-(t-.5)*dir*vec2(.41,.041);
	return texture(bed,vec3(uv,1.))*(1.-abs(t*2.-1.));
}

void fragment(){
	vec4 field=texture(bed,vec3(st,.0));
	float depth=pool_depth(field);
	vec2 q=field.xy*2.-1.;
	vec2 at_m=(st-.5)*vec2(1.2,12.)+vec2(-.15,3.6);
	float throat=1.-smoothstep(.28,.62,length(at_m*vec2(1.18,.97)));
	float discharge=smoothstep(.609,.91,flow.y);
	float d=length(point-CAMERA_POSITION_WORLD);
	float pixel=max(length(dFdx(point)),length(dFdy(point)));
	float clear=1.-smoothstep(.005,.032,pixel);
	float time=flow.w+seed;
	vec4 noise=drift(st,q,time)+drift(st,q,time+.5);
	float cut=smoothstep(.36,.973,field.a)*discharge;
	float rolling=(.68+.76*noise.b)*smoothstep(.15,.65,length(q));
	float curl=discharge*throat;
	float churn=max(.0,field.a-.6*field.a*field.a)*curl;
	float focus=clamp(.48*flow.x+.62*flow.z,.0,1.);
	vec2 slope=(noise.rg-.5)*(.062+.114*rolling+.29*curl+.28*churn)*focus;
	slope+=q*(.063*churn+.044*rolling*(noise.b-.5)*focus);
	vec3 up=normalize(vec3(slope.x,1.,slope.y));
	NORMAL=normalize(mat3(VIEW_MATRIX)*up);
	vec3 incident=normalize(point-CAMERA_POSITION_WORLD);
	vec3 ray=reflect(incident,up);
	float rim=pow(1.-max(.0,dot(up,-incident)),4.);
	vec3 reflection=art_color(mix(gas_horizon,gas_sky,smoothstep(.0,.89,ray.y)))+reflected_strike(ray,.13);
	if(gas_rt)reflection=trace_city(point+vec3(.0,.094,.0),ray,.065+.16*rolling);
	float beads=noise.a*(.21+.72*smoothstep(.25,.714,noise.b))*(.13+.52*rolling+.59*curl);
	float foam=clear*clamp((beads+.39*churn+.42*churn*noise.b)*focus,.0,1.);
	vec3 tint=art_color(vec3(.075,.137,.164));
	ALBEDO=mix(tint,art_color(vec3(.85,.91,.943)),foam);
	EMISSION=reflection*(.35+.55*rim)*(1.-foam*.81)+foam*vec3(.066,.094,.122);
	ROUGHNESS=.164+.145*foam+.106*rolling;
	SPECULAR=.39;
	float fade=(1.-smoothstep(11.,19.,d))*smoothstep(.0,.067,min(st.y,1.-st.y));
	float lip=1.-smoothstep(.014,.037,abs(depth)*.001);
	float cover=smoothstep(.31,2.57,min(level,depth))*(1.-cut*.92);
	ALPHA=cover*fade*clamp(.31+.29*rim+.48*foam+.04*lip,.0,.864);
}
