shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/road_contact.gdshaderinc"
varying flat vec3 strip;
uniform float clock=0.;
varying float fade;

void vertex(){
	strip=vec3(length(MODEL_MATRIX[1].xyz),INSTANCE_CUSTOM.yz);
	float age=max(0.,clock-INSTANCE_CUSTOM.x);
	fade=1.-smoothstep(10.,13.,age);
	if(fade<=0.)VERTEX=vec3(0.);
}

float grain_at(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	vec2 at = vec2((UV.x-.5)*.23,(.5-UV.y)*strip.x+strip.y);
	float pixel = max(length(dFdx(at)),length(dFdy(at)));
	float pressure = contact_print(at.x,at.y,strip.z,pixel);
	float edge = (1.-smoothstep(.67,1.,p.x))*smoothstep(0.,.154,(1.-p.y)*strip.x*.5);
	float grit = mix(grain_at(floor(at*157.)),.5,smoothstep(.002,.014,pixel));
	ALBEDO = art_color(vec3(0.061, 0.053, 0.048));
	ALPHA = edge * fade * (.26 + pressure*.59 + grit*.19);
}
