shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D hide_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
varying vec3 pos;

void vertex() {
	pos = VERTEX;
}

void fragment() {
	vec2 uv = vec2(pos.x+pos.z*0.49,pos.y+pos.z*0.38)*2.5;
	vec3 leather = texture(hide_map,uv).rgb;
	vec3 grain = texture(relief,uv).rgb;
	vec2 seat = vec2(abs(pos.x)-0.434,pos.y);
	float central = 1.0-smoothstep(0.125,0.141,abs(seat.x));
	float inset = smoothstep(0.7,0.72,pos.y)*(1.0-smoothstep(1.036,1.05,pos.y))*central;
	vec2 diamonds = vec2(seat.x*1.6+seat.y,seat.x*1.6-seat.y)*10.0;
	float stitch = min(abs(fract(diamonds.x)-0.5),abs(fract(diamonds.y)-0.5));
	float seam = 1.0-smoothstep(0.019,0.073,stitch);
	float seats = smoothstep(-0.889,-0.67,pos.z);
	ALBEDO = mix(art_color(vec3(0.10,0.12,0.14)),leather*vec3(0.85,0.88,0.95),seats);
	ALBEDO *= 0.90+(grain.x-0.50)*0.45+inset*(0.30-seam*0.63);
	ROUGHNESS = clamp(0.43+grain.y*0.3+seam*0.16*inset,0.24,0.96);
}
