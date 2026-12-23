shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
render_mode cull_disabled,unshaded,depth_draw_never;

global uniform float gas_tide_time;
global uniform vec4 gas_sun;
OBJECT_VALUE vec4 ejection; // start, horizontal direction, impulse
OBJECT_VALUE vec3 hue;
varying vec3 haze;
varying float softness;

void vertex(){
	vec4 seed=INSTANCE_CUSTOM;
	float age=max(.0,gas_tide_time-ejection.x-.067*seed.a);
	float amp=ejection.w;
	float speed=pow(seed.z,.53)*amp;
	vec3 origin=MODEL_MATRIX[3].xyz;
	vec2 axis=ejection.yz,side=vec2(-axis.y,axis.x);
	float a=seed.x*6.28318;
	vec2 dir=axis*(.48+.65*cos(a))+side*sin(a);
	vec3 v=vec3(dir.x*(.53+seed.y),1.25+seed.y*2.39,dir.y*(.53+seed.y))*speed;
	origin+=v*age;
	origin.y-=4.905*age*age;
	float diameter=(.011+.053*seed.w*seed.w)*amp*(.63+age*.65);
	vec3 pos=(VIEW_MATRIX*vec4(origin,1.)).xyz;
	vec2 run=(mat3(VIEW_MATRIX)*(v-vec3(.0,9.81*age,.0))).xy;
	vec2 t=normalize(run+vec2(.0001));
	pos.xy+=diameter*(VERTEX.x*t*(1.+.39*length(run))+VERTEX.y*vec2(t.y,-t.x));
	POSITION=PROJECTION_MATRIX*vec4(pos,1.);
	haze=hue*(.69+seed.x*.52)*mix(.72,1.,gas_sun.w);
	softness=(1.-smoothstep(.272*amp,.77*amp,age))*(.42+.51*seed.w);
}
void fragment(){
	float d=length((UV-.5)*2.);
	ALBEDO=haze;
	ALPHA=softness*(1.-smoothstep(.22,1.,d));
}
