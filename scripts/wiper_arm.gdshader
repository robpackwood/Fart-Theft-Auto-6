shader_type spatial;
#include "res://scripts/bodywork.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/wiper_motion.gdshaderinc"
uniform sampler2DArray surface_lift : filter_linear, repeat_disable;
global uniform vec4 gas_sun;
varying float strip;

void vertex(){
	int id=clamp(int(round(windscreen.x))-1,0,14);
	vec4 fit=sweep_fit[id];
	vec4 tilt=sweep_tilt[id];
	vec3 mount=blade_polar(fit,int(round(UV.y)));
	float angle=arm_angle(windscreen.y,fit.w);
	vec2 dir=vec2(cos(angle),sin(angle));
	vec2 side=vec2(-dir.y,dir.x);
	vec2 planar=mount.xy+dir*(mount.z*VERTEX.x/.64)+side*VERTEX.z;
	// Blender sampled the frontmost ray hit and both derivatives.
	vec3 slope=textureLod(surface_lift,vec3(planar.x*.5+.5,planar.y+.086,float(id)),.0).rgb;
	vec3 x_axis=vec3(1.,.0,.0);
	vec3 y_axis=vec3(.0,tilt.zw);
	vec3 up=vec3(.0,tilt.w,-tilt.z);
	vec3 contact=vec3(planar.x,tilt.xy+planar.y*tilt.zw)+up*slope.x;
	vec3 lift=normalize(up-x_axis*slope.y-y_axis*slope.z);
	vec3 arm=normalize((x_axis+up*slope.y)*dir.x+(y_axis+up*slope.z)*dir.y);
	vec3 wing=cross(arm,lift);
	strip=UV.x;
	VERTEX=crush(contact+lift*VERTEX.y,false);
	NORMAL=normalize(mat3(arm,lift,wing)*NORMAL);
}
void fragment(){
	float tip=float(strip>3.5);
	float metal=float(strip>2.5 && strip<3.5);
	float wet=clamp(windscreen.w*2.,.0,1.);
	ALBEDO=art_color(COLOR.rgb)*mix(1.,.69,wet);
	METALLIC=.28*(1.-tip)+.43*metal;
	ROUGHNESS=.46+.22*tip-.19*metal-.152*wet;
	float sky=.46+.54*gas_sun.w;
	float fresnel=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),4.);
	EMISSION=art_color(vec3(.37,.456,.55))*sky*(.18+.29*wet+.13*metal)*fresnel;
}
