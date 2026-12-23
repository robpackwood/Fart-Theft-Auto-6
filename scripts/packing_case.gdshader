shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"

uniform sampler2D walnut:repeat_enable,filter_linear_mipmap_anisotropic;
uniform bool wet;
varying vec3 p;
varying vec3 normal_m;
varying float exposure;
varying flat float part;
varying flat vec2 seed;
void vertex(){
	p=VERTEX;
	normal_m=NORMAL;
	part=UV.x;
	exposure=UV.y;
	seed=fract(MODEL_MATRIX[3].xz*vec2(.813,.324));
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment(){
	vec3 n=abs(normal_m);
	vec2 plane=n.y>max(n.x,n.z)?p.xz:vec2(n.z>n.x?p.x:p.z,p.y);
	vec2 dx=dFdx(plane),dy=dFdy(plane);
	float px=max(length(dx),length(dy));
	float detail=1.-smoothstep(.003,.024,px);
	float damp=wet?.471+.529*max(.0,normal_m.y):.0;
	vec3 paint=COLOR.rgb;
	float rough=.536;
	float metal=.0;
	float height=.0;
	if(part<1.5){
		metal=part>.5?.58:.24;
		rough=.393;
		if(detail>.0)paint=metal_finish(paint,plane+seed,.88,metal,detail,rough);
	}else if(part<3.5){
		// Grain follows the board. Cap rails run across the face,
		// separate cleats and packing timbers run along the load.
		bool upright=part>2.5;
		vec2 direction=upright?plane.yx:plane;
		float board=floor(direction.y*(n.y>.5?10.87:10.64));
		vec2 scale=vec2(.831,2.59);
		vec2 pos=direction*scale+seed+fract(vec2(.433,.613)*board);
		vec3 fibre=textureGrad(walnut,pos,(upright?dx.yx:dx)*scale,(upright?dy.yx:dy)*scale).rgb;
		float brightness=.793+fibre.r*.98-.459*fibre.g;
		float weather=1.-smoothstep(.094,.326,p.y);
		float corner=smoothstep(.47,.586,abs(p.x));
		paint*=brightness*(1.-weather*.27)*(1.-corner*.109)*(.86+.294*seed.x);
		rough=.56+.142*fibre.b+.119*weather;
		height=.0027*(fibre.r-fibre.g*.43);
	}else if(part<4.5){
		rough=.741;
		if(p.x<.075 && p.x>-.234 && p.y>.315 && p.y<.48){
			vec2 label=(plane-vec2(-.079,.398))/vec2(.294,.151);
			float band=floor(label.x*63.);
			float code=step(.52,fract(sin(band*18.85+seed.x)*1785.37));
			bool near=abs(label.x)<.407;
			float aa=1.-smoothstep(.001,.008,px);
			if(near && label.y<.037 && label.y>-.347)paint*=mix(.5,1.-.92*code,aa);
			if(near && label.y>.114 && label.y<.19)paint*=.14;
			if(label.x<.071 && near && label.y>.24 && label.y<.342)paint*=.27;
		}
	}else rough=.791;
	ALBEDO=paint*(.51+.49*exposure)*(1.-damp*.24);
	METALLIC=metal;
	AO=exposure;
	ROUGHNESS=clamp(rough-.219*damp,.135,.95);
	vec3 x=dFdx(VERTEX),y=dFdy(VERTEX);
	vec3 a=cross(y,NORMAL),b=cross(NORMAL,x);
	float det=dot(x,a);
	NORMAL=normalize(NORMAL-detail*sign(det)*(a*dFdx(height)+b*dFdy(height))/max(1.e-8,abs(det)));
}
