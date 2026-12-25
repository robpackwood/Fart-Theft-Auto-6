shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D concrete : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D steel : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float seconds=0.;
global uniform vec4 gas_front;
global uniform vec4 gas_sun;
global uniform vec3 gas_sky;
varying vec3 p;
varying vec3 axis;
varying flat float phase;

void vertex(){
	p=VERTEX;
	axis=NORMAL;
	phase=dot(MODEL_MATRIX[3].xz,vec2(.87,1.27));
}

void fragment(){
	int s=int(round(UV2.x));
	vec2 uv=abs(axis.y)>.64?p.xz:vec2(abs(axis.x)>.68?p.z:p.x,p.y);
	vec3 grit=texture(concrete,uv*2.21).rgb;
	vec3 grain=texture(steel,uv*vec2(1.69,3.29)).rgb;
	float rain=clamp(gas_front.y,0.,1.)*smoothstep(-.43,.61,axis.y+.43*grain.g);
	float day=smoothstep(.02,.43,gas_sun.w);
	vec3 paint=art_color(COLOR.rgb);
	bool aggregate=s==4 || s==14;
	float metal=s==2?.66:s==3?.84:s==5?.76:s==1?.28:.0;
	float rough=aggregate?.92:s==13?.81:s==3?.36:.56;
	float tape=s==11?1.:.0;
	if(s==15){
		float stripe=(p.z+p.y*.83)*3.43;
		float edge=abs(fract(stripe)-.5);
		float px=max(fwidth(stripe)*.55,.009);
		tape=mix(smoothstep(.243-px,.243+px,edge),.5,smoothstep(.19,.56,px));
		paint=mix(art_color(vec3(.947,.287,.04)),paint,tape);
	}
	vec3 n=aggregate?grit:grain;
	paint*=mix(.741+.51*n.r,.73+.42*n.b,float(aggregate));
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
	float dirt=(1.-smoothstep(.026,.213,p.y))*(.17+.48*grit.g);
	ALBEDO=paint*(1.-.29*dirt-.21*rain);
	ROUGHNESS=mix(rough,.22,rain*(aggregate?.63:.87));
	METALLIC=metal*(1.-dirt);
	NORMAL=normalize(NORMAL+vec3(n.rg-.5,.0)*(aggregate?.26:.059));
	float pulse=pow(.5+.5*cos(seconds*5.68+phase),4.);
	vec3 amber=vec3(1.,.266,.023);
	float flash=1.-smoothstep(.03,.42,distance(p,vec3(-1.224,.982,.27)));
	EMISSION=amber*mix(.048,.315,pulse)*flash*(1.-day);
	if(s==16)EMISSION+=amber*(.24+3.86*pulse);
	EMISSION+=paint*(1.-day)*tape*.26+gas_sky*max(.0,ray.y)*(.045+.21*rim)*(metal+.42*rain);
}
