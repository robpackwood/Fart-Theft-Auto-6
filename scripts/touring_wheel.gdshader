shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/object_values.gdshaderinc"
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform vec4 gas_sun;
OBJECT_VALUE bool key_on = false;
varying vec3 grip;

void vertex(){
	grip=VERTEX;
}

void fragment(){
	int finish=int(round(UV2.x));
	bool metal=finish==3;
	bool leather=finish<=2;
	bool inlay=finish==5;
	float footprint=max(length(dFdx(grip)),length(dFdy(grip)));
	float close=1.-smoothstep(.0005,.0022,footprint);
	vec3 n=normalize(NORMAL);
	vec2 uv=grip.xy+vec2(.477,-.57)*grip.z;
	vec3 hide=texture(relief,uv*3.48).rgb;
	vec3 dye=art_color(COLOR.rgb);
	// Perforations along the grip, softened under the driver's palms.
	vec2 radius=grip.xy*vec2(1.,.15/.138);
	float ring=length(radius);
	vec2 hole=vec2(atan(radius.y,radius.x+1.e-8)*192./TAU,(ring-.15)*281.);
	hole.x+=.5*mod(floor(hole.y),2.);
	float pores=(1.-smoothstep(.081,.206,length(fract(hole)-.5)))*close;
	float side=smoothstep(.096,.134,abs(grip.x));
	float polish=side*(1.-smoothstep(.035,.101,abs(grip.y-.057)));
	float height=.0;
	if(leather){
		float hole_at=pores*side*(1.-.56*polish);
		height=close*.00077*(hide.x-.5)-.00021*hole_at;
		dye*=1.+.47*close*(hide.y-.5)-.63*hole_at+.104*polish;
	}
	vec3 u=dFdx(VERTEX),v=dFdy(VERTEX);
	vec3 a=cross(v,n),b=cross(n,u);
	float det=dot(u,a);
	NORMAL=normalize(n-(a*dFdx(height)+b*dFdy(height))*sign(det)/max(1.e-10,abs(det)));
	float line=sin(7593.*grip.y+5.*hide.x)*close;
	ALBEDO=dye;
	METALLIC=metal?.77:inlay?.33:.0;
	ROUGHNESS=leather?.59-.156*polish+.165*height*1000.:(metal?.288+.052*line:.32);
	CLEARCOAT=inlay?.88:(finish==4?.36:.0);
	CLEARCOAT_ROUGHNESS=.17;
	if(finish==6 && key_on){
		EMISSION=vec3(.54,.81,.96)*(.97-.57*gas_sun.w);
	}
}
