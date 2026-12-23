shader_type spatial;
render_mode specular_disabled;
#include "res://scripts/palette.gdshaderinc"
varying vec2 track;
void vertex(){
	track = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}
float mark(float d, float r){
	float s = max(fwidth(d) * 0.8, 0.009);
	return 1.0-smoothstep(r-s, r+s, abs(d));
}
void fragment(){
	float x = abs(track.x);
	float z = 6.0-track.y;
	vec3 asphalt = vec3(0.25,0.246,0.395);
	float grain = fract(52.982 * fract(dot(floor(track*81.0),vec2(0.067,0.005837))));
	asphalt += 0.038*(grain-0.5);
	vec3 lane = mix(asphalt,vec3(0.34,0.304,0.473),1.0-smoothstep(1.16,1.23,x));
	float tick = mark(fract(z*0.50)-0.5,0.15);
	lane = mix(lane,vec3(0.88,0.85,0.89),0.65*mark(x-1.22,0.036)*tick);
	float outer = smoothstep(3.18,3.22,x);
	float chevron = smoothstep(0.21,0.24,fract(z*0.46 + x*0.7));
	lane = mix(lane,mix(vec3(0.87,0.22,0.39),vec3(1.0,0.78,0.27),chevron),outer);
	lane = mix(lane,vec3(1.0,0.98,0.93),mark(x-3.12,0.033));
	float seam = mark(fract(z*0.1)-0.5,0.0032);
	lane *= 1.0 - seam*0.25;
	lane *= 1.0 - 0.3*smoothstep(2.94,3.74,x);
	ALBEDO = art_color(lane);
	ROUGHNESS = 0.87;
}
