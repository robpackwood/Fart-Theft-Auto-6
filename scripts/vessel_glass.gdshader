shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/hull_motion.gdshaderinc"

OBJECT_VALUE int movement = 0;
varying vec3 point;
varying vec3 local;

void vertex(){
	local=VERTEX;
	float heave;
	mat3 axis=boat_pose(MODEL_MATRIX,movement,tide_clock(TIME),1.,heave);
	VERTEX=axis*VERTEX+vec3(0.,heave,0.);
	NORMAL=axis*NORMAL;
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec3 ray=normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL));
	float range=length(VERTEX);
	float facing=clamp(abs(dot(VIEW,NORMAL)),.0,1.);
	float fresnel=pow(1.-facing,4.);
	vec3 outside=art_color(mix(gas_horizon,gas_sky,smoothstep(.0,.62,ray.y)));
	if(ray.y<.0){
		vec3 blue=art_color(vec3(.048,.234,.324))*(.13+.87*gas_sun.w);
		outside=mix(outside,blue,smoothstep(.0,.28,-ray.y));
	}else if(gas_rt && range<80. && dot(ray.xz,point.xz)<0.){
		outside=mix(outside,trace_city(point,ray,.115),1.-smoothstep(55.,80.,range));
	}
	float shine=pow(max(.0,dot(ray,gas_sun.xyz)),516.);
	vec3 coat=art_color(vec3(.099,.168,.201));
	vec3 tinted=mix(coat,outside,.171+.648*fresnel)+vec3(1.,.88,.64)*shine*gas_sun.w;
	float distance_fade=smoothstep(34.,128.,range);
	float night=1.-gas_sun.w;
	bool saloon=movement==4 && local.y<4.;
	vec3 cabin=saloon?vec3(1.,.576,.233):vec3(.92,.502,.241);
	float level=saloon?2.67:(movement==4?4.82:1.815);
	float band=smoothstep(.0,.214,local.y-level)*(1.-smoothstep(.82,1.27,local.y-level));
	vec3 interior=art_color(cabin)*(.28+.53*band);
	tinted=mix(tinted,interior,night*(.169+.831*distance_fade));
	ALBEDO=tinted;
	ALPHA=mix(.331+.17*gas_sun.w+.47*fresnel,.976,distance_fade);
}
