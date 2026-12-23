shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
uniform bool lit = false;
uniform vec4 tint : source_color = vec4(1.0,0.94,0.78,1.0);
OBJECT_VALUE float lens_damage = 0.;
global uniform vec4 gas_sun;
varying vec2 lens;
void vertex() {
	// Two spun bowls in a single 400 mm wide fixture.
	lens = vec2(abs(VERTEX.x)-.109,VERTEX.y)/.091;
}
void fragment() {
	float radius=length(lens);
	float pixel=max(.001,length(fwidth(lens)));
	float detail=1.-smoothstep(.042,.24,pixel);
	float rim=smoothstep(.82,.98,radius);
	float bands=.5+.5*cos(lens.x*55.);
	float ribs=.5+.5*cos(lens.y*26.);
	float ridges=mix(.5,.71*bands+.29*ribs,detail);
	float glass=1.-smoothstep(.014,.046+pixel,abs(radius-.74));
	float optic=1.-smoothstep(.113,.39,radius);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	float sky=smoothstep(-.12,.28,ray.y);
	float strip=1.-smoothstep(.02,.205,abs(ray.y-.21));
	float day=.08+.92*clamp(gas_sun.w,0.,1.);
	ALBEDO=mix(vec3(.084,.101,.118)*(.7+.94*ridges),vec3(.025,.032,.041),rim);
	METALLIC=.42;
	ROUGHNESS=.16+.11*ridges+.29*rim;
	CLEARCOAT=.92;
	CLEARCOAT_ROUGHNESS=.12;
	vec3 shine=vec3(.72,.84,1.)*(.37*strip+.20*sky)*day*(.52+.68*ridges);
	EMISSION=shine+day*.12*glass*tint.rgb;
	float output_power=lit?2.89:.084;
	EMISSION+=tint.rgb*(1.-rim)*output_power*(.24+.38*ridges+.33*glass+1.25*optic);
	if(lens_damage>0.){
		float angle=atan(lens.x,lens.y+.0001);
		float fault=abs(fract(angle*1.75+.41+.08*sin(21.*radius))-.5);
		float crack=(1.-smoothstep(.014,.052+pixel,fault*radius))*detail;
		ALBEDO=mix(ALBEDO,vec3(.046,.058,.071)+vec3(.31)*crack,lens_damage);
		EMISSION*=1.-lens_damage;
		ROUGHNESS+=lens_damage*.33;
	}
}
