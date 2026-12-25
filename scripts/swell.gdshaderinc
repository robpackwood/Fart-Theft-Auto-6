// One wave field for offshore water, moorings and passing vessels.
// Return horizontal derivatives and elevation, plus orbital displacement.
// The hull filters out wavelengths too short to pitch the entire boat.
global uniform float gas_tide_time;
#include "res://scripts/storm.gdshaderinc"
float tide_clock(float fallback){
	return gas_tide_time>=0.?gas_tide_time:fallback;
}
global uniform vec4 gas_front;

// The moorings and the sea sample the same storm surge and lingering swell.
float offshore_gain() {
	return .859+.392*gas_air.z+.444*gas_front.y;
}
vec3 offshore_swell(vec2 p, float t, float gain, float detail, out vec2 orbit, out float crest) {
	vec4 k=vec4(.246,.423,.73,1.12);
	vec4 a=vec4(.39,.186,.093,.038)*gain;
	a.zw*=detail;
	vec4 dx=vec4(-.893,.362,-.184,.772);
	vec4 dz=vec4(.45,.932,.983,-.636);
	vec4 phase=k*(p.x*dx+p.y*dz)-sqrt(9.81*k)*t;
	vec4 h=sin(phase)*a;
	vec4 b=cos(phase)*a;
	orbit=.68*vec2(dot(b,dx),dot(b,dz));
	crest=dot(h*k,vec4(1.));
	return vec3(dot(b*k,dx),dot(b*k,dz),dot(h,vec4(1.)));
}
