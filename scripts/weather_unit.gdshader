shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://scripts/palette.gdshaderinc"
uniform sampler2D walnut : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D steel : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D canvas_fibres : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 draft;
global uniform vec4 gas_sun;
global uniform vec4 gas_front;
global uniform vec3 gas_sky;
global uniform vec3 gas_horizon;
varying vec3 p;
varying vec3 axis;

void vertex(){
	p=VERTEX;
	axis=NORMAL;
	if(abs(UV2.x-18.)<.1){
		// The bridle holds the first ring. A pulse of pressure travels
		// down the taper. Keep matching seam edges on the same curve.
		float t=clamp((p.z-.215)/.823,0.,1.);
		float beat=13.*draft.y-13.*t;
		float high=sin(beat)*.021+sin(1.68*beat)*.009;
		float cap=1.-draft.x;
		VERTEX.y+=t*(high-t*.12*cap);
		VERTEX.x+=sin(.62*beat-1.32)*.032*t;
		VERTEX.xy+=axis.xy*t*cap*.012*sin(2.*beat+p.x*35.);
		NORMAL.z+=NORMAL.y*t*(.17*cos(beat)+.24*cap);
		NORMAL=normalize(NORMAL);
	}
}

void fragment(){
	int s=int(round(UV2.x));
	vec2 uv=abs(axis.y)>.63?p.xz:vec2(abs(axis.x)>.72?p.z:p.x,-p.y);
	vec3 base=art_color(COLOR.rgb);
	vec3 salt=texture(oxide,uv*.832).rgb;
	vec3 relief=texture(steel,uv*3.85).rgb;
	float spec=s==17?.16:s==3?.29:s==2?.43:s==19?.19:.635;
	float metal=s==17?.87:s==3?.69:s==2?.63:s==1?.23:.0;
	float night=1.-smoothstep(.02,.56,gas_sun.w);
	float damp=clamp(gas_front.y,0.,1.)*smoothstep(-.33,.68,axis.y+.58*salt.r);
	float bump=.044;
	float lit=.019;
	if(s==8){
		float plank=floor((p.z+2.522)/.194);
		vec2 grain=vec2(uv.x*.611,uv.y*2.6)+plank*vec2(.25,.618);
		vec3 ash=texture(walnut,grain).rgb;
		base*=.45+.922*ash.r+.32*salt.g;
		float moss=(.5+.49*salt.g)*(1.-smoothstep(-1.27,-.41,p.y+.23*salt.r));
		base=mix(base,art_color(vec3(.106,.171,.148)),moss);
		base*=1.-.41*(1.-smoothstep(.069,.29,distance(p.xz,vec2(-.114,.32))));
		spec=.69;
		relief=ash;
		bump=.108;
	}else if(s==18 || s==14 || s==16){
		vec2 thread=s==18?vec2(p.x+p.y,p.z):uv;
		relief=texture(canvas_fibres,thread*vec2(3.46,4.48)).rgb;
		base*=.67+.54*relief.b+.13*relief.r;
		spec=.84;
		bump=.109;
		if(s==18){
			lit=.09+.23*max(.0,dot(-normalize(MODEL_NORMAL_MATRIX*axis),normalize(gas_sun.xyz)));
			float seam=abs(fract((p.z-.215)*6.075)-.5);
			base*=1.-.17*smoothstep(.45,.495,seam);
		}
	}else if(s==1 || s==2 || s==3){
		float pits=smoothstep(.622,.941,.71*salt.r+.47*salt.g);
		base=mix(base*(.76+.44*relief.g),art_color(vec3(.411,.216,.102)),.39*pits);
		spec+=.28*pits;
	}else if(s==20){
		lit=4.4;
	}else if(s==7)lit=.14+3.46*night;
	else if(s==15)lit=.12+.21*night;
	else if(s==19)metal=.48;
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float rim=pow(1.-clamp(dot(VIEW,n),.0,1.),3.);
	ALBEDO=base*(1.-damp*(s==8?.27:.09));
	ROUGHNESS=mix(spec,.19,damp*.79);
	METALLIC=metal;
	EMISSION=lit*base+mix(gas_horizon,gas_sky,smoothstep(.0,.72,ray.y))*(.036+.214*rim)*max(.0,ray.y)*(metal+.36*damp);
	NORMAL=normalize(n+vec3(relief.rg-.5,.0)*bump);
}
