shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"

// UV2.x is the Blender finish code. All spatial detail lives in the original
// rest frame so an open box and a moving tray hold their printed patterns.
uniform sampler2D crumb : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D finish : repeat_enable,filter_linear_mipmap_anisotropic;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D blister : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D relish : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
varying vec3 rest;
varying vec3 city_position;

void vertex(){
	rest=VERTEX;
	city_position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	int region=int(UV2.x+.5);
	vec2 uv=vec2(rest.x+.571*rest.y,rest.z-.913*rest.y);
	vec3 toasted=texture(crumb,uv*3.9).rgb;
	vec3 patina=texture(finish,uv*3.2).rgb;
	vec3 food=art_color(COLOR.rgb);
	float relief=0.;
	float rough=.71;
	float metal=0.;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 crust=texture(blister,uv*6.33).rgb;
	vec3 pickle=texture(relish,uv*9.41).rgb;
#else
	vec3 crust=toasted;
	vec3 pickle=patina;
#endif
	if(region==4){
		float brown=clamp(.49*toasted.g+.592*toasted.b+.327*crust.r,.0,.79);
		food*=1.+vec3(.49,.78,.98)*(toasted.r-.46)-vec3(.53,.84,.98)*brown;
		food*=1.+.34*(crust.g-.5)+.27*crust.b;
		relief=.00149*toasted.r-.00069*brown+.00064*crust.g;
		rough=.62+.174*toasted.g;
	}else if(region==5 || region==6){
		float fry=clamp(.42*toasted.g+.71*toasted.b+.36*pickle.g,.0,.93);
		food*=1.02+.48*(toasted.r-.47)+.42*(pickle.b-.5)-vec3(.48,.83,.97)*fry;
		relief=.00124*toasted.r-.00077*fry+.00059*pickle.b;
		rough=(region==5?.473:.319)+.11*toasted.g-.136*pickle.r;
	}else if(region==3 || region==7){
		metal=region==3?.71:.0;
		rough=.235+.194*patina.g;
		food*=1.+.21*(patina.b-.5)-.26*patina.r;
		relief=.00017*patina.b-.00028*patina.r;
	}else{
		float fibre=patina.b-.51+.173*(toasted.r-.5);
		food*=1.+.134*fibre-.12*patina.r;
		rough=region==1?.84:.59;
		relief=.00014*fibre;
	}

	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 a=cross(dy,NORMAL), b=cross(NORMAL,dx);
	float det=dot(dx,a);
	vec3 slope=(dFdx(relief)*a+dFdy(relief)*b)*sign(det)/max(abs(det),1.e-9);
	NORMAL=normalize(NORMAL-clamp(slope,vec3(-.32),vec3(.32)));
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float strip=pow(clamp(1.-abs(ray.y-.43)*.79,.0,1.),26.);
	vec3 shine=vec3(1.,.843,.633)*(.048+.153*metal)*strip*(1.-rough);
	EMISSION=city_supply(city_position)*(food*.047+shine+vec3(.034,.022,.012)*rim);
	ALBEDO=max(food,vec3(.0));
	METALLIC=metal;
	ROUGHNESS=rough;
}
