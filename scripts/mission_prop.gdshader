shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
global uniform vec4 gas_front;
global uniform vec4 gas_sun;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D die_texture : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D ink_stock : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D crust_detail : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D filling_detail : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D rolled_tin : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool afloat=false;
OBJECT_VALUE float ink_shift=0.;
varying vec3 local;
varying vec3 axis;
varying flat float coating;
void vertex(){
	local=VERTEX;
	axis=NORMAL;
	coating=UV2.x;
	COLOR.rgb=art_color(COLOR.rgb);
}
void fragment(){
	vec3 n=abs(axis);
	vec2 plane=n.y>max(n.x,n.z)?local.xz:(n.z>n.x?local.xy:local.zy);
	float size=afloat?1.56:1.;
	vec2 uv=plane*size+vec2(ink_shift,.37*ink_shift);
	vec4 field=texture(grain,uv);
	float wet=afloat?.72:gas_front.y;
	vec3 color=COLOR.rgb;
	float rough=.5,metal=.0,light=.0;
	float bump=.65;
	int finish=int(round(coating));
	if(finish==3){
		metal=.84;
		rough=.205+.146*field.z;
		color*=.92+.16*field.a;
		float aa=fwidth(length(local.xz));
		float groove=sin(526.*length(local.xz))*(1.-smoothstep(.002,.006,aa));
		rough+=.044*groove;
		bump=.27;
	}else if(finish==4){
		rough=.236+.43*field.z;
		color*=.934+.14*field.a;
		color=mix(color,art_color(vec3(.925,.804,.722)),.24*smoothstep(.69,.94,field.a));
	}else if(finish==5){
		rough=.68+.145*field.z;
		color*=.84+.32*field.a;
		bump=1.13;
	}else if(finish==6){
		// A printed paper wrap, with darker damp patches and pale abrasions.
		float wet_paper=smoothstep(.25,.67,field.b)*wet;
		color*=.945+.131*field.a-.245*wet_paper;
		color=mix(color,art_color(vec3(.87,.79,.69)),.45*smoothstep(.69,.95,field.a));
		rough=.37+.28*field.z-.22*wet_paper;
		bump=.37;
	}else if(finish==7){
		rough=.36;
		light=.057+.24*(1.-smoothstep(.0,.46,gas_sun.w));
		bump=.19;
	}else if(finish==8){
		rough=.31;
		light=.56+.85*(1.-smoothstep(.0,.46,gas_sun.w));
		bump=.14;
	}else if(finish>=9){
		wet=.0;
		if(finish==9){
			// Toasted crust, scattered flour and a much drier surface.
			rough=.78;
			color*=.66+.65*field.a;
			color=mix(color,vec3(1.,.83,.62),smoothstep(.68,.96,field.z)*.36);
			bump=1.38;
		}else if(finish==10){
			rough=.24+.27*field.z;
			color*=.78+.5*field.a;
			bump=.48;
		}else if(finish==11){
			// Printed wax paper. Filter the checks when looking across the shop.
			vec2 p=local.xz*124.;
			vec2 pattern=sin(p);
			vec2 tint=smoothstep(-.16,.16,pattern);
			float coverage=1.-smoothstep(.56,3.,length(fwidth(p)));
			float check=mix(.37,.24*(tint.x+tint.y)+.52*tint.x*tint.y,coverage);
			color=mix(color,vec3(.63,.024,.013),check);
			rough=.49;
			bump=.15;
		}else if(finish==12){
			color=mix(color,vec3(.06,.39,.10),1.-step(.08,ink_shift));
		}else{
			// Glass over brine and whole pickles in one opaque pass.
			float rim=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
			color=mix(color,vec3(.46,.63,.31),rim*.49);
			rough=.14;
			bump=.08;
		}
		light=.19;
	}
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Project each material in metres in the local frame so the relief stays
	// attached to the hand, the sandwiches and the floating cans.
	vec2 du=dFdx(uv),dv=dFdy(uv);
	if(finish==3){
		vec3 plate=textureGrad(rolled_tin,uv*3.14,du*3.14,dv*3.14).rgb;
		rough+=.167*(plate.r-.5)+.08*(plate.g-.5)+.237*plate.b;
		color=mix(color,art_color(vec3(.44,.323,.192)),plate.b*.34);
		field.xy+=.064*(plate.rg-.5);
	}else if(finish==4 || finish==5){
		vec3 mould=textureGrad(die_texture,uv*3.647,du*3.647,dv*3.647).rgb;
		color*=.932+.114*mould.g+.152*mould.b;
		color=mix(color,vec3(.56,.51,.47),.059*mould.b);
		rough+=.196*(mould.r-.5)-.12*mould.b;
		field.xy+=vec2(.103,.049)*(mould.rg-.5);
	}else if(finish==6 || finish==7 || finish==11){
		vec3 paper=textureGrad(ink_stock,uv*2.18,du*2.18,dv*2.18).rgb;
		color=mix(color,vec3(.77,.66,.505),.14*paper.g);
		color*=1.+.132*(paper.r-.5)+.086*(paper.b-.5);
		rough+=.093*(paper.r-.5)+.14*paper.g;
	}else if(finish==9){
		vec3 bread=textureGrad(crust_detail,uv*4.12,du*4.12,dv*4.12).rgb;
		color*=1.+vec3(.23,.57,.74)*(bread.g-.5)-.347*bread.r;
		color=mix(color,vec3(.947,.784,.512),.379*bread.b);
		rough+=.17*(bread.g-.5);
		field.xy+=.153*(bread.rg-.5);
	}else if(finish==10 || finish==12){
		vec3 veg=textureGrad(filling_detail,uv*6.,du*6.,dv*6.).rgb;
		color*=.84+.38*veg.b-.418*veg.g;
		rough-=.173*veg.r;
		field.xy+=.15*(veg.rg-.12);
	}
#endif
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec2 a=dFdx(uv),b=dFdy(uv);
	vec3 u=dx*b.y-dy*a.y;
	vec3 v=dy*a.x-dx*b.x;
	vec3 gradient=(u*(field.x-.5)+v*(field.y-.5))*sign(a.x*b.y-a.y*b.x);
	NORMAL=normalize(NORMAL+gradient*bump*inversesqrt(max(1.e-18,max(dot(u,u),dot(v,v)))));
	ALBEDO=color;
	METALLIC=metal;
	ROUGHNESS=clamp(rough*(1.-wet*.26),.13,.95);
	CLEARCOAT=finish==13?.93:(finish>=9?.018:.13+wet*.47);
	EMISSION=light*color;
}
