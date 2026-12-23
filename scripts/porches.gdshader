shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"

global uniform vec4 gas_sun;
uniform bool wet=false;
uniform sampler2D numerals:source_color,repeat_disable,filter_linear_mipmap_anisotropic;
varying flat vec4 address;
uniform sampler2D walnut:repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 axis;
varying flat float coating;
varying float light_access;
varying flat float power;

void vertex(){
	local=VERTEX;
	axis=abs(NORMAL);
	address=round(INSTANCE_CUSTOM*9.);
	power=city_supply(MODEL_MATRIX[3].xyz);
	coating=UV.x;
	light_access=UV.y;
}

void fragment(){
	vec3 hue=art_color(COLOR.rgb);
	vec2 wall=axis.x>axis.z ? local.zy : local.xy;
	vec2 uv=axis.y>.68 ? local.xz : wall;
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	float pixel=length(fwidth(local));
	float detail=1.-smoothstep(.008,.031,pixel);
	float night=(1.-smoothstep(.02,.38,gas_sun.w))*power;
	float shelter=step(3.94,local.z)*step(local.z,5.3)*(1.-smoothstep(1.58,2.067,abs(local.x)));
	float damp=wet ? 1.-shelter*.861 : .0;
	float metal=.0;
	float rough=.59;
	vec3 sheen=vec3(.0);
	float fixture=1.244;
	vec3 to_lamp=vec3(abs(local.x)-fixture,(local.y-2.181)*.68,local.z-4.188);
	if(coating==3.){
		float fresnel=pow(1.-max(.0,dot(normalize(NORMAL),VIEW)),2.);
		float glow=exp(-117.*dot(to_lamp.xy,to_lamp.xy));
		float ripple=.5+.5*cos(wall.x*711.+sin(local.y*148.));
		vec3 frosting=texture(powder_coat,uv*4.).rgb;
		float transmission=clamp(.76+.27*frosting.g-.11*ripple*detail,.0,1.);
		rough=.23;
		hue*=.54+.36*transmission;
		sheen=hue*(.107+.292*glow+night*(1.174+2.387*glow)*transmission);
		sheen+=fresnel*.153+smoothstep(.71,1.,ray.y)*.17;
	}else if(coating==2. || coating==7.){
		vec3 grain=texture(walnut,uv.yx*vec2(.834,1.894)).rgb;
		hue*=.816+.592*grain.r-.284*grain.g-.21*grain.b;
		rough=.591+.18*grain.b;
	}else{
		metal=coating==1. ? .78 : .118;
		rough=coating==1. ? .371 : .534;
		hue=metal_finish(hue,uv,coating==1.?.157:.25,metal,detail,rough);
		float sun=pow(max(.0,dot(normalize(gas_sun.xyz),ray)),96.)*gas_sun.w;
		vec3 sky=mix(vec3(.054,.032,.018),vec3(.254,.362,.482),smoothstep(-.067,.42,ray.y));
		sheen=(sky+sun*.951)*metal*mix(vec3(.36),hue,.68)*(.078+gas_sun.w*.77);
	}
	if(coating==4. && local.z>6.235 && dot(address,vec4(1.))>.5){
		// The plate is a single subpart of the housing. Reuse one
		// set of brass digits for all 219 signs in this draw path.
		float start=address.x>.5 ? 0. : 1.;
		float x=(local.x+2.154)/.083+2.+start*.5;
		float index=clamp(floor(x),start,3.);
		float digit=address[int(index)];
		vec2 slot=vec2(mod(digit,5.),floor(digit/5.));
		vec2 pos=vec2(.5+.568*(x-index-.5),.5-(local.y-1.162)*6.213);
		vec4 numeral=textureLod(numerals,(slot+clamp(pos,.01,.99))/vec2(5.,2.),clamp(log2(max(1.,pixel*1230.)),.0,4.));
		float relief=numeral.a*(1.-smoothstep(.25,.32,abs(pos.x-.5)));
		hue=mix(hue,numeral.rgb,relief);
		sheen+=numeral.rgb*relief*(.182+night*.265);
		metal=mix(metal,.49,relief);
	}
	float contact=.41+.59*smoothstep(.013,.232,local.y);
	float light=night*exp(-2.977*length(to_lamp));
	AO=light_access;
	ALBEDO=hue*contact*(.471+.529*light_access)*(1.-damp*.153);
	EMISSION=sheen*light_access+ALBEDO*vec3(1.,.64,.258)*light*1.291;
	ROUGHNESS=clamp(rough-.178*damp,.139,.91);
	METALLIC=metal;
	SPECULAR=.418+.16*metal;
}
