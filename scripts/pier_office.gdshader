shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"

uniform vec3 route : source_color;
uniform sampler2D walnut : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D oxide : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D steel : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform vec4 gas_sun;
global uniform vec4 gas_front;
global uniform vec3 gas_sky;
global uniform vec3 gas_horizon;
varying vec3 p;
varying vec3 face;

void vertex(){
	p=VERTEX;
	face=NORMAL;
}

void fragment(){
	vec2 uv=abs(face.y)>.72?p.xz:vec2(abs(face.x)>.72?p.z:p.x,-p.y);
	float lane=MODEL_MATRIX[3].x*.162;
	float course=floor((p.y-.324)*7.224);
	vec3 wood=texture(walnut,uv*vec2(.493,2.9)+vec2(.37,.03)*course).rgb;
	vec3 salt=texture(oxide,uv*vec2(.884,.371)+lane).rgb;
	vec3 grain=texture(steel,uv*1.68).rgb;
	int s=int(UV2.x+.5);
	float grit=smoothstep(.50,.876,salt.g*.374+salt.r*.87);
	float low=1.-smoothstep(.089,.64,p.y-.24*salt.r);
	float rough=.72;
	float metal=.0;
	float bump=.037;
	float gloss=.0;
	vec3 base=art_color(COLOR.rgb);
	float night=1.-smoothstep(.056,.57,gas_sun.w);
	float light=night*city_supply(MODEL_MATRIX[3].xyz);
	float emit=.014;
	if(s==21 || s==8){
		if(s==21)base*=route;
		float shadow=1.-smoothstep(2.51,2.982,p.y);
		base*=.31+.239*shadow+.965*wood.r+.091*wood.b;
		base=mix(base,vec3(.248,.187,.101),.412*grit*wood.r);
		grain=wood;
		bump=.096;
	}else if(s==22){
		base*=route*(.71+.49*grain.r);
		emit=.282*light;
	}else if(s==6){
		vec3 n=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		vec3 env=mix(gas_horizon,gas_sky,smoothstep(-.02,.45,n.y));
		float tint=1.-clamp(dot(NORMAL,VIEW),.0,1.);
		gloss=.54;
		rough=.18+.27*grit;
		base=base*(.38+.38*salt.g)+vec3(.182,.073,.018)*light;
		base+=env*smoothstep(-.031,.102,n.y)*(.13+.657*tint*tint);
		emit=.261+.91*light;
		bump=.017;
	}else if(s==7){
		emit=.061+light*4.45;
	}else if(s==15){
		emit=.154+light*.527;
	}else if(s==4){
		base*=.49+.99*salt.g+.159*grain.r;
		rough=.892;
		grain=salt;
		bump=.148;
	}else{
		metal=s==1?.19:s==3?.758:.633;
		rough=s==1?.52:s==3?.341:.412;
		base=mix(base*(.73+.56*grain.r),vec3(.221,.093,.028),grit*.49);
		gloss=.29;
	}
	float wet=clamp(gas_front.y,0.,1.)*smoothstep(-.22,.711,face.y+salt.r*.642);
	base*=1.-.53*low-.12*wet;
	float lamp=1.-smoothstep(.0,1.018,distance(vec2(abs(p.x),p.y),vec2(2.227,2.516)));
	float counter=1.-smoothstep(.0,1.483,distance(vec2(abs(p.x),p.y),vec2(1.844,1.922)));
	float spread=p.z<-2.872?lamp:p.z>-.1?counter:.0;
	ALBEDO=base;
	ROUGHNESS=mix(rough,.163,.72*wet);
	METALLIC=metal;
	SPECULAR=.34+.28*gloss;
	EMISSION=base*(emit+spread*spread*light*vec3(1.37,.868,.35));
	NORMAL=normalize(NORMAL+vec3(grain.rg-.5,.0)*bump);
}
