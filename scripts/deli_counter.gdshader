shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
global uniform vec4 gas_sun;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D crust_detail : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D filling_detail : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D toasted : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D porcelain : repeat_enable,filter_linear_mipmap_anisotropic;
uniform bool on_counter=false;
uniform vec3 alarm=vec3(.0); // meter impulse, sustained surprise, source bearing
varying vec3 p;
varying vec3 world_point;

void vertex(){
	p=VERTEX;
	int part=int(UV.y+.5);
	float shock=alarm.x;
	float held=alarm.y;
	if(part>0 && part<6){
		float x=VERTEX.x+.083;
		// Separate pivots for painted eyes and brows, and a quieting
		// gesture from the glove. No transform affects the sign bracket.
		if(part==1 || part==2){
			VERTEX.y+=(VERTEX.y-.144)*(.17*held+.21*shock);
			if(part==2){
				VERTEX.x+=.029*alarm.z-.014*held;
				VERTEX.y-=.034*held+.014*shock;
			}
		}else if(part==3){
			VERTEX.y+=.047*held+.051*shock-.27*held*x;
		}else if(part==4){
			VERTEX.xy+=(VERTEX.xy+vec2(.025,.11))*vec2(.31,.62)*(shock+held*.61);
		}else{
			vec2 offset=VERTEX.xy-vec2(.216,-.251);
			float angle=.57*shock+.56*held;
			VERTEX.xy+=mat2(vec2(cos(angle)-1.,sin(angle)),vec2(-sin(angle),cos(angle)-1.))*offset;
			VERTEX.z+=.019*shock;
		}
	}
	world_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	int part=int(UV.x+.5);
	vec2 plane=vec2(p.x+.58*p.z,p.y-.46*p.z);
	float sun=clamp(gas_sun.w,.0,1.);
	float grid=city_supply(world_point);
	vec3 spice=texture(toasted,plane*1.86).rgb;
	vec3 worn=texture(porcelain,plane*1.17).rgb;
	vec3 colour=art_color(COLOR.rgb);
	float rough=.427;
	float metal=.0;
	float shine=.0;
	float relief=.0;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec2 dx_oven=dFdx(plane),dy_oven=dFdy(plane);
#endif
	if(part==4){
		// Toast the shoulders of the loaf without covering the crumb.
		colour*=vec3(1.07,1.,.96)+vec3(.42,.83,1.05)*(spice.r-.5)-.52*spice.g-.33*spice.b;
		relief=.0024*spice.r-.00097*spice.g;
		rough=.81;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 bread=textureGrad(crust_detail,plane*3.67,dx_oven*3.67,dy_oven*3.67).rgb;
		colour*=1.+vec3(.23,.57,.74)*(bread.g-.5)-.312*bread.r;
		colour=mix(colour,vec3(.947,.798,.56),.283*bread.b);
		relief+=.00071*(bread.g-.5)-.0012*bread.r;
#endif
	}else if(part==5 || part==6){
		colour*=1.+.45*(spice.r-.5)-.34*spice.b+.218*spice.g;
		rough=.291+.18*spice.r;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 sliced=textureGrad(filling_detail,plane*5.72,dx_oven*5.72,dy_oven*5.72).rgb;
		colour*=.85+.32*sliced.b-.37*sliced.g;
		rough-=.138*sliced.r;
#endif
		relief=.0015*spice.r-.00053*spice.g;
	}else if(part==3 || part==9){
		float side=UV.y>6.5?1.:-1.;
		float chase=part==9?.844+.156*side*sin(TIME*7.8):1.;
		colour=mix(colour,art_color(vec3(1.,.186,.042)),alarm.y*(part==9?.93:.68));
		shine=chase*(1.534+1.21*sun+.95*alarm.x);
		rough=.24;
	}else{
		if(part==1)rough=.732;
		if(part==2){
			metal=.74;
			rough=.224+.119*worn.b;
		}
		colour*=1.+.126*(worn.b-.5)-.143*worn.r;
		relief=.00024*worn.b-.00038*worn.r;
		rough+=worn.g*.17;
	}
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 a=cross(dy,NORMAL),b=cross(NORMAL,dx);
	float det=dot(dx,a);
	vec3 slope=(dFdx(relief)*a+dFdy(relief)*b)*sign(det)/max(abs(det),1.e-9);
	NORMAL=normalize(NORMAL-clamp(slope,vec3(-.28),vec3(.28)));
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float strip=pow(1.-abs(ray.y-.37)*.681,18.);
	float sunspot=pow(max(.0,dot(gas_sun.xyz,ray)),63.);
	vec3 sky=vec3(.73,.93,1.)*strip*(.073+.61*metal);
	vec3 rim=sky+vec3(1.,.723,.355)*sunspot*(.123+.39*metal);
	float fill=on_counter?.074:.284+.124*(1.-sun);
	EMISSION=grid*(colour*(shine+fill)+rim*(1.-rough)+vec3(1.,.63,.26)*(.053*edge));
	METALLIC=metal;
	ROUGHNESS=rough;
	ALBEDO=max(colour,vec3(.0));
}
