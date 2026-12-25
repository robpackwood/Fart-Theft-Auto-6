shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D walnut : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D steel : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D tile : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 p;
varying vec3 axis;
void vertex(){
	p=VERTEX;
	axis=NORMAL;
}
void fragment(){
	int s=int(UV2.x+.5);
	vec2 uv=abs(axis.y)>.762?p.xz:vec2(abs(axis.x)>.746?p.z:p.x,-p.y);
	vec3 timber=texture(walnut,uv*vec2(.336,1.983)+floor(p.y*4.81)*.135).rgb;
	vec3 bronze=texture(steel,uv*2.628).rgb;
	vec3 brick=texture(tile,uv*1.686).rgb;
	vec3 grain=timber;
	vec3 base=art_color(COLOR.rgb);
	float beam=0.;
	float metal=0.;
	float rough=.765;
	float lift=.109;
	if(s==8){
		base*=.469+1.13*timber.r+.076*timber.g;
		rough=.552+.243*bronze.g;
	}else if(s==4){
		base*=.587+1.439*brick.g;
		rough=.917;
		lift=.192;
		grain=brick;
	}else if(s==7){
		beam=3.482;
		lift=.021;
	}else if(s==6){
		float folds=cos(uv.x*46.19+.715*sin(4.*p.y));
		base*=.317+.169*folds+.046*sin(112.*uv.x)+.218*bronze.r;
		lift=.048;
		rough=.279;
		metal=.336;
		beam=.758;
	}else if(s==15){
		beam=.626;
	}else{
		metal=s==5?.729:.58;
		base*=.623+.859*bronze.g;
		rough=.28+.264*bronze.b;
		lift=.069;
		grain=bronze;
	}
	ALBEDO=base;
	ROUGHNESS=rough;
	METALLIC=metal;
	EMISSION=base*(beam+.038);
	NORMAL=normalize(NORMAL+vec3(grain.rg-.5,.0)*lift);
}
