shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://scripts/palette.gdshaderinc"
varying vec3 point;
void vertex() {
	point = VERTEX;
}
void fragment(){
	vec3 normal = normalize(NORMAL);
	vec3 world = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normal);
	float rim = 1.0-abs(dot(normal,VIEW));
	float band = smoothstep(-0.07,0.02,world.y);
	float amber = 1.0-smoothstep(-0.89,-0.19,world.y);
	vec3 bottom = mix(vec3(0.53,0.15,0.05),vec3(1.0,0.66,0.054),amber);
	vec3 top = mix(vec3(1.0,0.69,0.03),vec3(1.0,0.97,0.54),smoothstep(0.16,0.9,world.y));
	vec3 metal = mix(bottom,top,band);
	float sharp = 1.0-smoothstep(0.0,0.17,abs(world.y-0.16));
	float shine = smoothstep(0.963,1.0,sin(atan(point.z,point.x)*2.0-TIME*2.3));
	metal += vec3(1.0,0.85,0.67)*(sharp*0.50+shine*0.30+rim*rim*0.70);
	ALBEDO = art_color(metal);
}
