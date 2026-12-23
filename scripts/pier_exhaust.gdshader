shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
#include "res://scripts/palette.gdshaderinc"

global uniform vec4 gas_sun;
global uniform vec4 gas_front;
uniform sampler2D flow:repeat_enable,filter_linear_mipmap;
uniform float tick;
varying vec2 spin;
varying flat vec4 state;

void vertex(){
	// Signed time on a short loop keeps GL's half-precision instance
	// data accurate even after spending a long time on the pier.
	float age=mod(tick-8.*INSTANCE_CUSTOM.x+.004,8.);
	float power=INSTANCE_CUSTOM.y;
	vec2 drift=(INSTANCE_CUSTOM.zw-.5)/.151;
	float seed=fract(float(INSTANCE_ID)*.6180339);
	float a=seed*6.283+(.7+seed*1.6)*age;
	vec2 roll=vec2(cos(a),sin(a));
	vec3 p=MODEL_MATRIX[3].xyz;
	p.xz+=drift*age+roll*age*(.047+.21*age);
	p.y+=.078+age*(1.13+power*.716+seed*.682);
	float span=.197+.093*power+age*(1.31+.711*power+.27*seed);
	float view_fade=smoothstep(.65,2.61,distance(CAMERA_POSITION_WORLD,p));
	spin=mat2(roll,vec2(-roll.y,roll.x))*(UV-.5);
	state=vec4(age,power,seed,view_fade);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*span,0.),
		vec4(INV_VIEW_MATRIX[1].xyz*span,0.),vec4(INV_VIEW_MATRIX[2].xyz,0.),vec4(p,1.));
}

void fragment(){
	float age=state.x, power=state.y, seed=state.z;
	vec2 uv=spin*.584+vec2(seed,seed*.734+age*.187);
	vec3 shape=texture(flow,uv).rgb-.5;
	vec2 distortion=shape.rg*.28;
	float detail=texture(flow,uv*1.73+distortion+vec2(age*.13,0.)).b;
	float radius=length(spin+distortion);
	float density=1.-smoothstep(.01,.463,radius-.138*shape.b);
	density*=1.-smoothstep(.36,.49,length(spin));
	density*=smoothstep(.0,.069,age)*(1.-smoothstep(.122,.918,age));
	float light=clamp(.5+.67*shape.b-.67*spin.y,.0,1.);
	vec3 smoke=mix(vec3(.118,.125,.156),vec3(.651,.675,.703),light)*(.415+.552*gas_sun.w);
	ALBEDO=art_color(smoke);
	ALPHA=density*state.w*(.009+.225*power+.013*gas_front.y)*(.458+.844*detail);
}
