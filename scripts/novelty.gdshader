shader_type spatial;
#include "res://scripts/palette.gdshaderinc"

global uniform vec4 gas_sun;
varying vec3 local;
void vertex(){local=VERTEX;}

void fragment(){
	float metal=1.-step(.45,abs(UV.x-2.));
	float rubber=1.-step(.45,abs(UV.x-1.));
	float lamp=1.-step(.45,abs(UV.x-3.));
	float wood=1.-step(.45,abs(UV.x-4.));
	vec3 n=normalize(NORMAL);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float rim=pow(1.-clamp(dot(n,normalize(VIEW)),.0,1.),2.);
	float spec=pow(1.-min(1.,abs(ray.y-.52)),21.);
	float sun=pow(max(.0,dot(normalize(gas_sun.xyz),ray)),110.);
	vec3 shine=mix(vec3(.72,.88,1.),vec3(.99,.92,.84),metal);
	float detail=sin(482.*(local.x+local.y)+sin(local.z*45.+local.y*153.))*sin(local.z*750.);
	float grain=sin(684.*local.x+sin(local.z*17.)*4.+sin(local.x*177.)*3.);
	ALBEDO=art_color(COLOR.rgb)*(1.+detail*.055*rubber+.135*wood*grain);
	EMISSION=ALBEDO*(.13+lamp*1.21)+art_color(shine)*(.24*spec+.39*sun+.109*rim)*(1.-.7*rubber);
	ROUGHNESS=.275+rubber*.37+wood*.115-metal*.097;
	METALLIC=metal*.66;
	SPECULAR=.38+(metal*.21);
}
