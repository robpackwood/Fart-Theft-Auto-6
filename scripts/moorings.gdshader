shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/stone_finish.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"

global uniform vec4 gas_sun;
uniform sampler2D walnut:repeat_enable,filter_linear_mipmap_anisotropic;
uniform bool storm;
uniform float seconds;
uniform vec3 breach=vec3(0.);
OBJECT_VALUE bool afloat=false;
OBJECT_VALUE bool breakaway=false;
OBJECT_VALUE vec3 hull_color=vec3(.702,.242,.146);
varying vec3 position_at_rest;
varying vec3 face;
varying flat float finish;
varying flat float power;
varying float exposure;

void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	finish=UV.x;
	exposure=UV.y;
	power=lamp_supply(root.xz);
	position_at_rest=VERTEX;
	face=NORMAL;
	if(breakaway && breach.z>0. && distance(root.xz,breach.xy)<breach.z)VERTEX.y-=5.;
	if(afloat){
		// One rigid motion per hull. Only the line flexes between its
		// gunwale eye and the stationary cleat on the dock.
		float strength=storm?1.43:1.;
		float roll=sin(dot(root.xz,vec2(.63,.35))-seconds*1.60);
		float pitch=cos(root.z*.65+seconds*1.22);
		float weight=finish==9.?clamp((2.64-abs(VERTEX.z))/1.27,.0,1.):1.;
		float r=.018*roll*strength, q=.009*pitch*strength;
		mat2 heel=mat2(vec2(cos(r),sin(r)),vec2(-sin(r),cos(r)));
		mat2 tilt=mat2(vec2(cos(q),sin(q)),vec2(-sin(q),cos(q)));
		vec3 point=VERTEX;
		point.xy=heel*point.xy;
		point.yz=tilt*point.yz;
		point.y+=strength*(.022*roll+.016*pitch);
		VERTEX=mix(VERTEX,point,weight);
		NORMAL.xy=heel*NORMAL.xy;
		NORMAL.yz=tilt*NORMAL.yz;
	}
	if(finish==5.)COLOR.rgb=hull_color;
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment(){
	vec3 pt=position_at_rest;
	vec3 n=abs(face);
	vec2 p=n.y>max(n.x,n.z)?pt.xz:vec2(n.x>n.z?pt.z:pt.x,pt.y);
	vec2 dx=dFdx(p),dy=dFdy(p);
	float size=max(length(dFdx(pt)),length(dFdy(pt)));
	float near=1.-smoothstep(.008,.061,size);
	float detail=1.-smoothstep(.037,.17,size);
	float wet=storm?.47+.53*max(.0,face.y):.0;
	vec3 paint=COLOR.rgb;
	float metal=.0;
	float rough=.58;
	float bump=.0;
	vec3 light=vec3(.0);
	if(finish==2.){
		rough=.784;
		paint=stone_finish(paint,p,dx,dy,vec2(.66,.19),.87,.86,.82,wet,.77,bump,rough);
	}else if(finish==3.){
		float dark=1.-smoothstep(.021,.48,gas_sun.w);
		float rib=.5+.5*cos(158.*p.x);
		paint*=.84+.192*rib*near;
		rough=.227;
		light=paint*power*dark*(3.52+rib*near*.49);
	}else if(finish==7.||finish==8.){
		vec2 wood=finish==7.?vec2(pt.x,pt.z+pt.y):vec2(pt.z,pt.x+pt.y);
		vec3 grain=texture(walnut,wood*vec2(.65,1.55)).rgb;
		float relief=grain.r-.378-.19*grain.g-.264*grain.b;
		paint*=1.+detail*clamp(relief*1.72,-.51,.38);
		rough=.34+detail*(.193*grain.g+.117*grain.b);
		bump=.00121*relief;
	}else if(finish==4.||finish==9.){
		float braid=sin(dot(pt,vec3(393.,307.,373.)));
		paint*=.9+.19*braid*near;
		bump=.0007*braid;
		rough=.82;
	}else{
		bool raw=finish==1.;
		rough=raw?.317:.426;
		metal=raw?.717:.117;
		if(detail>.0){
			vec2 scale=vec2(.83,.53);
			vec3 flow=textureGrad(runoff_map,p*scale,dx*scale,dy*scale).rgb;
			float salt=1.-smoothstep(-.03,.15,pt.y);
			float wear=.12+.63*flow.r*flow.g+.31*salt;
			paint=metal_finish(paint,p*1.207,wear,metal,detail,rough);
			paint*=1.-.213*flow.r*detail;
			bump=.00057*flow.b;
		}
	}
	ALBEDO=paint*(.52+.48*exposure)*(1.-.213*wet);
	ROUGHNESS=clamp(rough-.182*wet,.123,.951);
	METALLIC=metal;
	AO=exposure;
	EMISSION=light;
	vec3 u=dFdx(VERTEX),v=dFdy(VERTEX);
	vec3 a=cross(v,NORMAL),b=cross(NORMAL,u);
	float det=dot(u,a);
	NORMAL=normalize(NORMAL-near*sign(det)*(a*dFdx(bump)+b*dFdy(bump))/max(.00000001,abs(det)));
}
