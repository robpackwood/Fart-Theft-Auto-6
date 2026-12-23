shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/stone_finish.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"

uniform bool wet = false;
uniform sampler2D limestone : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 axis;
varying flat vec2 origin;
varying flat float surface;
varying float exposure;

void vertex() {
	local=VERTEX;
	axis=NORMAL;
	origin=MODEL_MATRIX[3].xz;
	surface=UV.x;
	exposure=UV.y;
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment() {
	vec3 n=abs(axis);
	vec2 plane=n.y>max(n.x,n.z)?local.xz:vec2(n.x>n.z?local.z:local.x,local.y);
	vec2 dx=dFdx(plane), dy=dFdy(plane);
	float detail=1.-smoothstep(.008,.041,max(length(dx),length(dy)));
	vec2 offset=fract(origin*vec2(.313,.457));
	float damp=wet?.49+.51*max(.0,axis.y):.0;
	float splash=1.-smoothstep(-.116,.061,local.y);
	vec3 paint=COLOR.rgb;
	float relief=.0;
	float rough=.78;
	float metal=.0;
	if(surface<.5) {
		vec3 grain=textureGrad(limestone,plane*.91+offset,dx*.91,dy*.91).rgb;
		float tide=splash*(.22+.78*grain.b);
		float age=.52+.44*offset.x;
		float stains=smoothstep(.52,.86,grain.b)*(.44+.56*splash);
		paint*=.88+.26*grain.r-.26*grain.g-.21*stains-.22*tide;
		relief=.00155*(grain.r-.55*grain.g);
		paint=stone_finish(paint,plane,dx,dy,origin,age,.74,stains,damp,1.,relief,rough);
		paint*=1.-damp*(.154+.24*tide);
		rough+=.054*grain.g-.282*damp;
	} else if(surface<1.5) {
		metal=.634;
		rough=.448-.159*damp;
		paint=metal_finish(paint,plane+offset,.34,metal,detail,rough);
	} else {
		paint*=1.-.31*damp;
		rough=.842-.167*damp;
	}
	vec3 x=dFdx(VERTEX), y=dFdy(VERTEX);
	vec3 u=cross(y,NORMAL), v=cross(NORMAL,x);
	float det=dot(x,u);
	NORMAL=normalize(NORMAL-(dFdx(relief)*u+dFdy(relief)*v)*sign(det)/max(1.e-8,abs(det)));
	ALBEDO=paint*(.62+.38*exposure);
	ROUGHNESS=clamp(rough,.134,.964);
	METALLIC=metal;
	AO=exposure;
}
