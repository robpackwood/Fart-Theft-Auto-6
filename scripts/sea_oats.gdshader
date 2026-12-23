shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"
varying float up;
varying float group;

void vertex() {
	vec2 center = MODEL_MATRIX[3].xz;
	float t = dot(center,vec2(0.74,0.43));
	float eddy = sin(TIME*2.83+t*3.14+VERTEX.z*6.34);
	float wind = sin(TIME*1.39+t)+0.27*eddy;
	group = 0.5+0.5*sin(t*4.97);
	up = smoothstep(0.0,0.35,VERTEX.y);
	vec3 motion = vec3(0.22*wind,0.0,0.067*eddy);
	vec2 gust = vec2(dot(motion,normalize(MODEL_MATRIX[0].xyz)),dot(motion,normalize(MODEL_MATRIX[2].xyz)));
	VERTEX.xz += gust * VERTEX.y * VERTEX.y;
	COLOR.rgb = art_color(COLOR.rgb);
}
void fragment() {
	float light = 0.41+0.34*up+0.38*UV.y;
	float rib = 1.0-smoothstep(0.012,0.13,abs(UV.x-0.5));
	float straw = smoothstep(0.42,0.99,UV.y)*group;
	vec3 tint = mix(vec3(0.75,0.93,0.85),vec3(1.16,1.07,0.87),group);
	ALBEDO = mix(COLOR.rgb*tint,art_color(vec3(0.82,0.70,0.35)),straw*0.34)*light*(1.0+rib*0.22);
	AO = 0.41+0.59*up;
	ROUGHNESS = 0.82;
	BACKLIGHT = ALBEDO*0.51;
	SPECULAR = 0.14;
}
