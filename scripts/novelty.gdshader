shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"

global uniform vec4 gas_sun;
uniform sampler2D walnut:repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 street_at;
varying vec3 axis;

void vertex(){
	local=VERTEX;
	street_at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(NORMAL);
}

void fragment(){
	float metal=1.-step(.45,abs(UV.x-2.));
	float rubber=1.-step(.45,abs(UV.x-1.));
	float lamp=1.-step(.45,abs(UV.x-3.));
	float wood=1.-step(.45,abs(UV.x-4.));
	vec3 n=normalize(NORMAL);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float rim=pow(1.-clamp(dot(n,normalize(VIEW)),.0,1.),2.);
	float spec=pow(1.-min(1.,abs(ray.y-.52)),21.);
	float sun=pow(max(.0,dot(normalize(gas_sun.xyz),ray)),110.)*gas_sun.w;
	vec3 shine=mix(vec3(.72,.88,1.),vec3(.99,.92,.84),metal);
	float pixel=length(fwidth(local));
	float fine=1.-smoothstep(.006,.026,pixel);
	float micro=1.-smoothstep(.0016,.008,pixel);
	vec2 board=axis.y>.62?local.xz:vec2(axis.x>.56?local.z:local.x,local.y);
	float grain=sin(482.*(local.x+local.y)+sin(local.z*45.+local.y*153.))*sin(local.z*750.);
	float power=city_supply(street_at);
	ALBEDO=art_color(COLOR.rgb)*(1.+micro*grain*.055*rubber);
	ROUGHNESS=.275+rubber*.37+wood*.115-metal*.075;
	METALLIC=metal*.66;
	SPECULAR=.38+(metal*.21);
	if(metal>.5 && fine>.001){
		ALBEDO=metal_finish(ALBEDO,board,.55,.73,fine,ROUGHNESS);
	}else if(wood>.5 && fine>.001){
		vec3 veneer=texture(walnut,board*vec2(.76,1.34)).rgb;
		ALBEDO*=1.+fine*(.84*(veneer.r-.5)-.22*veneer.g-.34*veneer.b);
		ROUGHNESS+=fine*(.13*veneer.g+.17*veneer.b);
	}
	EMISSION=ALBEDO*(.13+lamp*1.21)+art_color(shine)*(.24*spec+.39*sun+.109*rim)*(1.-.7*rubber);
	EMISSION*=mix(.053,1.,power);
}
