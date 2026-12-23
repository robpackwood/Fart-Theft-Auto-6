shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/bodywork.gdshaderinc"
uniform sampler2D finish_map : repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 fitting;
void vertex() {
	fitting = VERTEX;
	VERTEX = crush(VERTEX,false);
}
void fragment() {
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW,normalize(NORMAL));
	float chrome = step(0.28,COLOR.g)*step(COLOR.r,COLOR.b);
	float red = step(0.89,COLOR.r) * (1.0-chrome);
	vec2 thread = vec2(fitting.x+fitting.z,fitting.y+fitting.z)*155.0;
	float fiber = 0.5+0.5*sin(thread.x+thread.y)*sin(thread.x-thread.y);
	float weave = (1.0-smoothstep(0.52,2.52,length(fwidth(thread))))*(1.0-chrome)*(1.0-red)*fiber;
	ALBEDO = art_color(COLOR.rgb);
	ALBEDO += art_color(vec3(0.063,0.074,0.081))*weave;
	vec2 uv = vec2(fitting.x+fitting.z,fitting.y);
	float brush = texture(finish_map,uv*vec2(0.34,5.8)).r;
	float road = texture(finish_map,uv*0.64).r;
	float salt = smoothstep(0.31,0.75,road)*(1.0-smoothstep(0.21,0.58,fitting.y))*(1.0-red);
	ALBEDO = mix(ALBEDO,art_color(vec3(0.33,0.30,0.28)),salt*0.39);
	ROUGHNESS = 0.31-0.11*chrome+weave*0.12+salt*0.25+(brush-0.5)*0.18;
	METALLIC = 0.48 + 0.23*chrome;
	float drl = step(0.94,COLOR.b)*step(0.76,COLOR.g)*step(COLOR.r,0.66);
	EMISSION = red * vec3(0.96,0.062,0.086)+drl*vec3(0.82,1.29,1.72);
	EMISSION += vec3(0.58,0.78,1.0) * smoothstep(0.12,0.68,ray.y) * (chrome*0.45 + 0.095);
	EMISSION += vec3(0.52,0.68,0.88)*(1.0-smoothstep(0.01,0.13,abs(ray.y-0.21)))*(0.076+chrome*0.39);
	EMISSION *= (1.0-0.46*salt)*(1.0+0.28*(brush-0.5)*chrome);
	// The three boards are separate pieces of weathered lumber.
	if (fitting.y>1.6 && COLOR.r-COLOR.g>.115) {
		vec2 wood=vec2(fitting.x+fitting.y,fitting.z);
		float rings=texture(finish_map,wood*vec2(1.47,.043)).r;
		float cuts=texture(finish_map,wood*vec2(6.13,.123)).r;
		float fiber_line=sin(wood.x*419.+16.*rings);
		ALBEDO*=.48+.66*rings+.32*cuts+.094*fiber_line*(1.-smoothstep(.002,.014,fwidth(wood.x)));
		METALLIC=.0;
		ROUGHNESS=.71+.16*cuts;
		EMISSION*=.04;
	}
	if (crush_a.w > 0.0) {
		vec4 point = nearest_hit(fitting);
		float breakage = smoothstep(0.3,0.82,point.w)*(1.0-smoothstep(0.39,0.73,distance(point.xyz,fitting)));
		EMISSION *= 1.0-breakage;
		ROUGHNESS += breakage*0.35;
	}
}
