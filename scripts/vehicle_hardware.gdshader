shader_type spatial;
#include "res://scripts/bodywork.gdshaderinc"
#include "res://scripts/wing_glass.gdshaderinc"

uniform sampler2D finish_map : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D detail_map : source_color, filter_linear_mipmap_anisotropic;
uniform bool polished = false;
varying vec3 part;

void vertex() {
	part = chassis_point(VERTEX,true);
	// The donor's spherical stalk protrudes through the chrome backing.
	// Seat its end 16 mm inside the housing, also on the moving door.
	vec3 local=vec3(abs(part.x),part.yz)-wing_frame.xyz;
	if(wing_frame.w>.5 && !polished && abs(local.x)<.078 && abs(local.y)<.055 && abs(local.z)<.034){
		VERTEX.x-=max(.0,local.z+.016)/.94;
	}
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
	vec3 dp=abs(vec3(abs(part.x),part.yz)-wing_frame.xyz);
	if(polished && wing_frame.w>.5 && all(lessThan(dp,vec3(.087,.059,.024)))){
		EMISSION=wing_image(part,mat3(MODEL_MATRIX),(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*-normalize(VIEW));
		METALLIC=.14;
		ALBEDO=vec3(.004);
		SPECULAR=.054;
		ROUGHNESS=.116;
	}
	if (crush_a.w > 0.0) {
		vec4 hit = nearest_hit(part);
		float dull = hit.w*(1.0-smoothstep(0.11,0.71,distance(part,hit.xyz)));
		EMISSION *= 1.0-dull;
		ROUGHNESS += 0.44*dull;
	}
}
