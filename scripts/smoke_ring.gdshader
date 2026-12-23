shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"
uniform float age=0.;

void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}

void fragment(){
	vec2 q=(UV-.5)*vec2(2.,2.38);
	float mist=mineral_field(q*6.+vec2(.64,1.21)*age);
	float whorl=mineral_field(q*17.-vec2(.87,-1.6)*age);
	float size=.045+.6*(1.-exp(-age*2.23))+.082*age;
	float d=length(q)-size+(.5-mist)*.13+(.5-whorl)*.075;
	float soft=.061+.092*age;
	float swirl=1.-smoothstep(.0,soft+.031*mist,abs(d));
	float vapor=swirl*(.48+.36*mist+.3*whorl);
	float rim=1.-smoothstep(.0,soft*.74,abs(d+.032+.035*q.y));
	ALBEDO=art_color(mix(vec3(.43,.715,.19),vec3(.916,.994,.574),clamp(.22+rim*.58+.31*whorl-q.y*.12,0.,1.)));
	ALPHA=clamp(vapor*smoothstep(0.,.14,age)*(1.-smoothstep(.54,1.92,age)),0.,.93);
}
