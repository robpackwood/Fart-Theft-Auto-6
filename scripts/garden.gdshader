shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool rain;
varying float height;
void vertex() {
	height = VERTEX.y;
	vec3 at = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float wave = sin(2.05*TIME+at.x*1.32+at.z)+0.32*cos(3.67*TIME-at.x);
	VERTEX.xz += vec2(0.079,0.053)*height*height*wave*(rain ? 1.7 : 1.0);
	COLOR.rgb = art_color(COLOR.rgb);
}

void fragment() {
	float edges = abs(UV.x-0.5)*2.0;
	float deep = smoothstep(0.03,0.45,height);
	vec2 atlas = vec2(0.258+(UV.x-0.5)*0.147*UV2.y,0.359-UV.y*0.322);
	vec3 pixels = texture(photo,atlas).rgb;
	vec3 n = texture(relief,atlas).rgb;
	float rib = 1.0-smoothstep(0.015,0.083,edges);
	float curl = 0.5+0.5*sin(UV.y*37.0+UV.x*6.8);
	float weather = rain ? 0.79 : 1.0;
	float stem = step(1.5, UV2.x);
	float petal = step(0.5, UV2.x)-stem;
	vec3 leaf = COLOR.rgb*(0.34+deep*0.71+rib*0.17);
	leaf *= vec3(0.64,0.71,0.85)+pixels*1.12;
	leaf = mix(leaf,art_color(vec3(0.54,0.42,0.18)),smoothstep(0.88,1.0,UV.y)*0.43);
	vec3 petal_color = mix(art_color(vec3(0.98,0.58,0.11)),COLOR.rgb,smoothstep(0.06,0.43,UV.y));
	petal_color *= 0.69+0.35*UV.y+0.13*edges+0.056*curl+0.14*pixels.g;
	ALBEDO = mix(mix(leaf,petal_color,petal),COLOR.rgb*0.71,stem)*weather;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = (1.0-stem)*(0.57-0.38*petal);
	AO = 0.47+0.53*deep;
	ROUGHNESS = (rain ? 0.28 : 0.61)+0.13*petal;
	SPECULAR = 0.18+0.11*float(rain);
	BACKLIGHT = ALBEDO*(0.29+0.18*petal);
}
