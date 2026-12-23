shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled, unshaded;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"

varying vec3 p;
varying vec2 pane;
varying vec3 normal;
uniform bool wet;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D train_pane : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D wash : repeat_enable,filter_linear_mipmap_anisotropic;
#endif

void vertex(){
	pane=VERTEX.zy;
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec3 eye=p-CAMERA_POSITION_WORLD;
	vec3 ray=normalize(eye);
	vec3 n=normalize(normal);
	float rim=pow(max(.0,1.+dot(n,ray)),2.);
	
	float near=1.-smoothstep(18.,37.,length(eye));
	float trail=0.;
	if(wet&&near>.0){
		// Drops follow the glass, including on the sliding doors.
		float streak=room_lottery(vec2(floor(pane.x*43.),11.));
		vec2 grid=vec2(pane.x,pane.y+TIME*(.094+.321*streak))*vec2(43.,6.);
		float drop=room_lottery(floor(grid));
		vec2 d=fract(grid)-.5;
		d.x+=.08*sin(38.*pane.y+streak*6.);
		trail=(1.-smoothstep(.018,.138,length(d*vec2(1.,.4))))*step(.86,drop);
		trail+=.314*(1.-smoothstep(.021,.081,abs(d.x)))*step(.86,drop)*smoothstep(-.052,.068,d.y)*(1.-smoothstep(.22,.45,d.y));
		vec2 beads=pane*121.;
		trail+=.431*step(.781,room_lottery(floor(beads)))*(1.-smoothstep(.027,.187,length(fract(beads)-.5)));
		trail*=near;
		n=normalize(n+vec3(.0,trail*.087,.0));
	}
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 wipe=texture(train_pane,pane*vec2(1.29,1.87)).rgb;
	vec3 streaks=texture(wash,pane*vec2(2.47,2.12)).rgb;
	float damp=wet?near:.0;
	trail+=damp*(.29*streaks.r+.53*streaks.g);
	n=normalize(n+vec3(.0,.011,.018)*near*(wipe.b-.5));
#endif
	vec3 r=reflect(ray,n);
	vec3 sky=art_color(mix(gas_horizon,gas_sky,smoothstep(-.1,.6,r.y)));
	if(gas_rt&&length(eye)<95.)sky=mix(trace_city(p+n*.234,r,.16),sky,smoothstep(79.,95.,length(eye)));
	float interior=1.-smoothstep(1.,2.,length(eye));
	ALBEDO=sky*.535+art_color(vec3(.066,.146,.218))+vec3(trail*.27);
	ALPHA=clamp(.213+.39*rim+trail*.42-.142*interior,.085,.72);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	float smudge=(wipe.g-.35)*.113+.23*wipe.r;
	ALBEDO+=near*vec3(.175,.183,.221)*smudge;
	ALPHA=clamp(ALPHA+near*smudge,.085,.72);
#endif
}
