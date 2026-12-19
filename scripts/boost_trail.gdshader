shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled, fog_disabled;
#include "res://scripts/palette.gdshaderinc"
uniform float power;
uniform bool spill;
void fragment() {
	float t=UV.y;
	float x=UV.x*2.0-1.0;
	float beat=sin(TIME*35.0-t*21.0)+.65*sin(TIME*53.-t*37.+x*6.);
	float sign_x=MODEL_MATRIX[3].x;
	float twist=sin(18.0*t-TIME*26.0+sign_x);
	float reach=(0.44+0.56*power)*(0.93+0.05*beat);
	float y=t/reach;
	float w=0.26+0.39*smoothstep(0.0,0.25,y)-0.50*smoothstep(0.25,1.15,y);
	float d=abs(x+0.14*twist*t)/max(w+0.065*beat,0.01);
	float stream=(1.0-smoothstep(0.17,1.12,d))*(1.0-smoothstep(0.27,0.99,y));
	float core=(1.0-smoothstep(0.15,0.64,d))*(1.0-smoothstep(0.0,0.68,y));
	float cells=cos(48.*t+sin(TIME*24.)*.7)*.5+.5;
	vec3 paint=mix(vec3(.06,.49,1.),vec3(.45,1.0,.041),smoothstep(.0,.53,y));
	paint=mix(paint,vec3(.83,1.0,1.0),core*(.78+.22*cells));
	paint+=vec3(.38,.48,.52)*core*power*(.4+.6*cells);
	stream*=.92+.14*cells;
	float spit=(1.0-smoothstep(0.035,0.12,abs(abs(x)-0.34-t*0.45)))*smoothstep(0.62,1.0,twist)*(1.0-y);
	if(spill) {
		paint=mix(vec3(.06,.5,1.),vec3(.46,1.,.05),t);
		float r=length(vec2(x,t*2.0-0.95));
		ALPHA=power*(0.49+0.06*beat)*(1.0-smoothstep(0.0,1.0,r));
	} else {
		ALPHA=power*clamp(stream+core*0.28+spit,0.0,1.0);
	}
	ALBEDO=art_color(paint);
}
