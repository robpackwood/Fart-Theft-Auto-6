shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://scripts/palette.gdshaderinc"
void fragment(){
	vec3 normal=normalize(NORMAL);
	float edge=1.0-max(0.0,dot(VIEW,normal));
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normal);
	float high=smoothstep(-0.3,0.8,ray.y);
	// Thin bands in the lacquer follow the inflatable's curved seams.
	float ribs=abs(fract(UV.x*8.0)-0.5);
	float seam=1.0-smoothstep(0.001,0.008+fwidth(UV.x),ribs);
	vec3 vinyl=mix(vec3(0.72,0.035,0.14),vec3(1.0,0.31,0.09),smoothstep(-0.74,0.75,normal.y));
	vec3 rim=mix(vec3(1.0,0.12,0.47),vec3(1.0,0.72,0.27),high);
	float lamps=pow(max(0.0,dot(ray,normalize(vec3(0.46,0.77,0.34)))),15.0);
	lamps+=0.55*pow(max(0.0,dot(ray,normalize(vec3(-0.66,0.45,0.34)))),42.0);
	vinyl=art_color(vinyl);
	rim=art_color(rim);
	ALBEDO=vinyl*(1.0-0.066*seam);
	EMISSION=vinyl*0.16+rim*(0.54*edge*edge+0.11*high)+vec3(1.0,0.72,0.53)*lamps*0.65;
	ROUGHNESS=0.20;
	SPECULAR=0.44;
}
