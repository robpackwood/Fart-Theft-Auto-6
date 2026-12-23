shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/particle_volume.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 burn;
global uniform vec4 gas_sun;
global uniform vec3 gas_sky;
varying flat vec4 parcel;
varying flat vec2 lighting;
varying vec2 billow;

void vertex(){
	parcel=INSTANCE_CUSTOM;
	float angle=parcel.z*5.53+(parcel.z-.5)*parcel.x*2.;
	billow=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*(UV-.5);
	vec3 sun=(VIEW_MATRIX*vec4(gas_sun.xyz,0.)).xyz;
	lighting=vec2(sun.x,-sun.y);
	mat4 orient=mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	MODELVIEW_MATRIX=VIEW_MATRIX*orient;
	VERTEX.xy*=parcel.w;
}

void fragment(){
	float age=parcel.x;
	vec2 p=billow*.106+vec2(parcel.z,parcel.z*.63+age*.127);
	vec2 flow=vec2(texture(grain,p).r,texture(grain,p*1.46+.431).r)-.5;
	vec2 q=p*1.86+flow*.069+age*vec2(.017,.014);
	float structure=texture(grain,q).r;
	float detail=texture(grain,q*2.46+flow*.054).r;
	float cloud=flow.x*.28+structure*.51+detail*.21+.14;
	float r=length(billow);
	float soft=1.-smoothstep(.17,.496,r);
	float density=soft*smoothstep(.025,.38,.42-r+(cloud-.54)*.71);
	float light=dot(UV-.5,lighting)*.49+smoothstep(.18,.76,cloud)*.36;
	light+=.21*smoothstep(.14,.44,r);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 volume=volume_at(billow+.5+flow*.073,age);
	density=mix(density,volume.r,.48);
	light=clamp(light+.31*(volume.g-.326)+.22*volume.b,.0,1.);
#endif
	vec3 coal=art_color(mix(vec3(.058,.051,.063),vec3(.418,.383,.386),clamp(light,0.,1.)));
	vec3 ash=art_color(mix(vec3(.246,.255,.29),vec3(.658,.682,.687),light));
	float cool=smoothstep(.09,.97,age);
	vec3 c=mix(coal,ash,cool*.51+.18*(1.-burn.y));
	c*=.23+.77*gas_sun.w;
	float firelight=(1.-smoothstep(.01,.32,age))*burn.y*(1.1-UV.y*.44);
	c+=art_color(vec3(1.,.38,.058))*firelight*(.06+.48*structure+.83*burn.z);
	ALBEDO=c;
	ALPHA=parcel.y*density*smoothstep(.71,2.78,-VERTEX.z);
}
