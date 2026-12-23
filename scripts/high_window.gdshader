shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

#include "res://scripts/glass_finish.gdshaderinc"
uniform sampler2D streets : source_color,filter_linear,repeat_disable;
uniform bool close_up=false;
uniform float moisture=0.;
uniform vec2 size_m=vec2(8.,2.2);
uniform vec3 room_color: source_color=vec3(.46,.31,.19);
global uniform vec4 gas_sun;
varying vec3 ray;
void vertex(){
	ray=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz - VERTEX;
}
float hash21(vec2 p){
	return fract(sin(dot(mod(p,128.),vec2(127.1,311.7)))*43758.5453);
}
void fragment(){
	vec3 v=normalize(ray);
	vec2 q=UV;
	vec2 mm=UV*size_m;
	float fres=pow(1.-clamp(v.z,0.,1.),3.);
	float rain=0.;
	vec2 wet=vec2(0.);
	if(moisture>.01){
		vec2 t=mm*vec2(32.,23.);
		float row=hash21(vec2(floor(t.x),51.));
		t.y-=TIME*(.27+.45*row)*step(.81,row);
		vec2 seed=floor(t);
		vec2 r=fract(t)-.5;
		r-=vec2(hash21(seed+8.),hash21(seed+19.))*.51-.255;
		r.x*=1.21;
		float drop=(1.-smoothstep(.117,.183,length(r)))*step(1.-moisture*.8,hash21(seed));
		wet=r*drop*.063;
		rain=drop*max(0.,r.y*4.);
	}
	vec3 film=glass_condition(mm,min(UV,1.-UV)*size_m,moisture,length(ray));
	vec2 view_uv=close_up?SCREEN_UV:q;
	wet+=vec2(film.x,-film.x)*.124;
	vec3 city=texture(streets,clamp(view_uv+wet,vec2(.001),vec2(.999))).rgb;
	float day=smoothstep(.01,.69,gas_sun.w);
	// The room-side reflection is parallax-correct at the ceiling plane.
	vec2 point=(q-vec2(.5))*size_m;
	float yr=(1.53+point.y)/max(.018,-v.y);
	vec2 projection=point.xx*vec2(1.,0.)-v.xz*yr;
	vec2 quad=abs(mod(projection+vec2(1.65,1.8),vec2(3.3,3.6))-vec2(1.65,1.8))-vec2(.61,.127);
	float lights=1.-smoothstep(.001,.067,length(max(quad,vec2(.0))));
	lights*=smoothstep(-10.,-6.,projection.y);
	float soil=1.-smoothstep(.001,.09,min(min(q.y,1.-q.y)*size_m.y,min(q.x,1.-q.x)*size_m.x));
	vec3 inside=room_color*(.54+.27*(1.-v.y))+vec3(1.,.89,.67)*lights*.94;
	ALBEDO=mix(city*vec3(.942,.984,1.006),inside,.032+fres*.32+.104*(1.-day))+.042*rain+.035*soil;
	ALBEDO=pane_finish(ALBEDO,film,inside);
}
