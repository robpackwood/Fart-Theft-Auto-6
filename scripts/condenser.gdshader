shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"
uniform float motor;
uniform bool wet;
uniform bool night;
varying flat vec2 seed;
varying flat float freight;
varying flat float voltage;
varying vec3 at;
varying vec3 axis;
varying float tag;
varying float shade;

void vertex() {
	at=VERTEX;
	axis=NORMAL;
	tag=UV.x;
	shade=UV.y;
	vec3 base=MODEL_MATRIX[3].xyz;
	vec2 lot=floor(base.xz/23.);
	seed=fract(vec2(dot(lot,vec2(.243,.78)),dot(base.xz,vec2(.333,.159))));
	freight=lot.x<=-3. && lot.y<=1. && mod(lot.x+lot.y,3.)>.1?1.:.0;
	voltage=city_supply(base);
	if(tag>7.5){
		float a=(voltage>.5?motor:.0)+6.2831853*seed.y;
		mat2 rot=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		vec2 pivot=vec2(-.131,.0);
		VERTEX.xy=rot*(VERTEX.xy-pivot)+pivot;
		NORMAL.xy=rot*NORMAL.xy;
	}
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment(){
	vec3 n=abs(axis);
	vec2 p=n.y>max(n.x,n.z)?at.xz:vec2(n.x>n.z?at.z:at.x,at.y);
	float px=max(length(dFdx(at)),length(dFdy(at)));
	float detail=1.-smoothstep(.004,.023,px);
	float water=wet?.56+.44*max(.0,axis.y):.0;
	float age=.51+.32*seed.x+.17*freight;
	vec3 dye=COLOR.rgb;
	vec3 glow=vec3(.0);
	float rough=.515;
	float metal=.0;
	if(tag<2.5){
		vec3 stain=texture(powder_coat,p*vec2(1.9,.68)+seed).rgb;
		float edge=smoothstep(.225,.302,abs(at.y));
		float rust=smoothstep(.53,.83,stain.b)*age*(.46+.54*edge);
		metal=tag<.5?.229:tag<1.5?.677:.789;
		rough=.534-metal*.21;
		if(tag<.5){
			dye*=mix(vec3(.901,.971,.987),vec3(1.038,.955,.846),seed.x);
			dye*=mix(vec3(1.),vec3(.85,.571,.323),freight);
		}
		if(detail>.0)dye=metal_finish(dye,p+seed,.621*age,metal,detail,rough);
		dye=mix(dye,art_color(vec3(.426,.237,.158)),rust*.7);
		rough+=rust*.165;
	}else if(tag>7.5){
		metal=.34;
		rough=.53;
	}else if(tag>3.5 && tag<4.5){
		glow=voltage*dye*(night?2.6:1.1);
		rough=.248;
	}
	ALBEDO=dye*(.56+.44*shade)*(1.-.163*water);
	AO=shade;
	ROUGHNESS=clamp(rough-.171*water,.125,.95);
	METALLIC=metal;
	EMISSION=glow;
}
