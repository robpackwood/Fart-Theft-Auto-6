shader_type spatial;
#include "res://scripts/palette.gdshaderinc"

uniform bool lit = false;
uniform vec4 tint : source_color = vec4(1.0,0.94,0.78,1.0);
varying vec3 lens;

void vertex() {
	lens = VERTEX*2.0;
}

void fragment() {
	float edge = max(abs(lens.x),abs(lens.y));
	float seal = smoothstep(0.82,0.94,edge);
	vec2 pair = vec2((abs(lens.x)-0.409)*2.12,lens.y);
	float radius = length(pair);
	float groove = 1.0-smoothstep(0.10,0.15+fwidth(radius),abs(radius-0.613));
	float stripes = mix(0.5+0.5*cos(lens.x*109.0),0.5,smoothstep(0.01,0.08,fwidth(lens.x)));
	float optic = 1.0-smoothstep(0.15,0.43,radius);
	vec3 reflection = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float chrome = smoothstep(-0.05,0.64,reflection.y)*0.6+0.3*stripes;
	ALBEDO = mix(art_color(vec3(0.19,0.24,0.29))+chrome*0.22,art_color(vec3(0.065,0.072,0.093)),seal);
	ROUGHNESS = mix(0.21,0.47,seal);
	METALLIC = 0.32;
	EMISSION = (1.0-seal)*tint.rgb*(groove*0.65+stripes*0.12+optic*0.61)*(lit ? 2.8 : 0.56);
}
