shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
global uniform float gas_portrait_time;
global uniform vec4 gas_sun;
uniform bool marquee = true;
OBJECT_VALUE float pressure = 0.;
varying vec3 crock;

void vertex(){
	crock=VERTEX;
	if(UV.x>2.5){
		float t=max(.0,gas_portrait_time);
		float u=mod(t,3.4);
		float bounce=max(.0,1.-pow(abs(u-1.57)*4.3,2.));
		bounce+=.33*max(0.,1.-pow(abs(u-1.96)*7.,2.));
		float lift=marquee?bounce:pressure;
		float angle=lift*(.19+.065*sin(17.*t));
		float c=cos(angle),s=sin(angle);
		mat2 rot=mat2(vec2(c,s),vec2(-s,c));
		VERTEX.xy=rot*(VERTEX.xy-vec2(0.,.43))+vec2(.0,.43+.213*lift);
		NORMAL.xy=rot*NORMAL.xy;
		if(UV.x>4.5){
			VERTEX.x+=.067*sin(t*2.07+VERTEX.y*7.3)*smoothstep(.61,1.1,crock.y);
		}
	}
}

void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float rim=1.-abs(dot(n,normalize(VIEW)));
	float height=clamp(crock.y*2.74,.0,1.);
	float metal=float(abs(UV.x-2.)<.5||abs(UV.x-4.)<.5);
	vec3 tint=COLOR.rgb;
	if(UV.x<.5)tint=mix(vec3(.48,.044,.081),tint,height);
	float spec=pow(1.-min(1.,abs(ray.y-.52)),10.);
	float sky=smoothstep(-.03,.62,ray.y);
	float sun=pow(max(.0,dot(normalize(gas_sun.xyz),ray)),81.);
	vec3 shine=mix(vec3(.82,.91,1.),vec3(.99,.78,.44),metal);
	ALBEDO=art_color(tint);
	EMISSION=ALBEDO*(marquee?.39:.15)+art_color(shine)*(.078*sky+.27*spec+.41*sun+.14*rim*rim);
	ROUGHNESS=.198-.04*metal;
	METALLIC=metal*.42;
	if(UV.x>4.5){
		ALBEDO=vec3(.13,.113,.012);
		EMISSION=art_color(tint)*1.57;
	}
}
