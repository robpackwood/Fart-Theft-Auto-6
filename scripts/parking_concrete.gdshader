shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/formed_concrete.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"

uniform sampler2D aggregate : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform bool wet = false;
varying vec3 world;
varying vec3 axis;

void vertex(){
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis = abs(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment(){
	vec2 p = axis.y>.69 ? world.xz : vec2(axis.x>.6 ? world.z : world.x,world.y);
	float grit = aggregate_relief(aggregate,p*.91);
	vec3 brushed = broom_marks(p,dFdx(p),dFdy(p));
	float splash = (1.-smoothstep(.18,.44,world.y))*(.45+.66*mineral_field(p*vec2(5.,1.9)));
	float cement = smoothstep(.56,.67,COLOR.g)*(1.-smoothstep(.17,.25,COLOR.r-COLOR.b));
	float lens = step(.88,COLOR.r);
	float droplets = float(wet)*(.53+.42*axis.y);
	float salt = mineral_field(p*6.6);
	vec3 dye = art_color(COLOR.rgb);
	dye *= mix(.94,concrete_tone(brushed,droplets)*(.81+grit*1.19+salt*.19),cement);
	ALBEDO = dye*(1.-.49*splash-.24*droplets);
	ROUGHNESS = clamp(mix(.48,.87,cement)+grit*.24-.31*droplets,.17,.94);
	METALLIC = (1.-cement)*.21;
	EMISSION = dye*lens*.115;
	AO = 1.-splash*.35;
}
