shader_type spatial;
#include "res://scripts/bodywork.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D finish_map : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D detail_map : source_color, filter_linear_mipmap_anisotropic;
uniform bool polished = false;
varying vec3 part;

void vertex() {
	part = chassis_point(VERTEX,true);
	VERTEX = crush(VERTEX,true);
}

void fragment() {
	vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float grazing = 1.0-abs(dot(NORMAL,VIEW));
	vec3 finish = texture(detail_map,UV).rgb;
	float sky = smoothstep(-0.07,0.41,ray.y);
	float glint = 1.0-smoothstep(0.02,0.17,abs(ray.y-0.26));
	vec2 st = vec2(part.x+part.z,part.y)+body_finish.xy;
	float brush = texture(finish_map,st*vec2(0.21,4.62)).r-0.5;
	float weather = texture(finish_map,st*0.71).r;
	float soil = smoothstep(0.29,0.82,weather)*(1.0-smoothstep(0.23,0.76,part.y))*(0.46+body_finish.z);
	ALBEDO = mix(finish,art_color(vec3(0.29,0.26,0.25)),soil*0.31);
	ROUGHNESS = (polished ? 0.17 : 0.44)+brush*0.15+soil*0.32;
	METALLIC = polished ? 0.90 : 0.14;
	EMISSION = art_color(vec3(0.56,0.69,0.82))*(sky*0.52+glint*0.47+grazing*0.12)*(polished ? 1.0 : 0.092);
	EMISSION *= (1.0+brush*0.22)*(1.0-soil*0.58);
	if (crush_a.w > 0.0) {
		vec4 hit = nearest_hit(part);
		float dull = hit.w*(1.0-smoothstep(0.11,0.71,distance(part,hit.xyz)));
		EMISSION *= 1.0-dull;
		ROUGHNESS += 0.44*dull;
	}
}
