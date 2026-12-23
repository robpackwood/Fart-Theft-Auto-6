shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, world_vertex_coords, cull_disabled;

#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"
varying flat vec3 lamp_color;
varying vec2 footprint;
varying vec2 street;

void vertex() {
	// Find the meeting point of the wet road and the line from the
	// camera to the mirrored active lens. Red sits higher than green.
	vec2 post = MODEL_MATRIX[3].xz;
	float lamp_height = INSTANCE_CUSTOM.a;
	vec2 sight = CAMERA_POSITION_WORLD.xz-post;
	float d = length(sight);
	vec2 direction = sight/max(0.001,d);
	vec2 side = vec2(direction.y,-direction.x);
	float eye = max(0.3,CAMERA_POSITION_WORLD.y);
	float k = lamp_height/(eye+lamp_height);
	vec2 hit = post+sight*k;
	float facing = abs(dot(direction,normalize(MODEL_MATRIX[2].xz)));
	float gain = smoothstep(0.12,0.62,facing)*smoothstep(1.9,5.0,d)
		*(1.0-smoothstep(26.0,62.0,d))*(1.0-smoothstep(4.0,12.0,eye));
	lamp_color = art_color(INSTANCE_CUSTOM.rgb)*gain;
	footprint = vec2(dot(side,VERTEX.xz-post),dot(direction,VERTEX.xz-post))*2.0;
	float depth = clamp(d*0.27,1.0,6.0)*min(1.0,2.4/eye);
	street = hit + side*footprint.x*(0.46+0.004*d) + direction*footprint.y*depth;
	VERTEX.xz = gain>0.001 ? street : post;
}

void fragment() {
	vec2 block = abs(mod(street+11.5,23.0)-11.5);
	float road = 1.0-smoothstep(4.21,4.49,min(block.x,block.y));
	float rocks = mineral_field(street*10.5);
	float drift = mineral_field(street*3.8);
	float ring = sin(dot(street,vec2(61.3,24.1))+TIME*6.0+drift*9.0);
	float crest = rocks+0.11*ring;
	vec2 p = footprint;
	p.x += (drift-0.5)*0.34 + (crest-0.5)*0.17;
	float streak = exp(-p.x*p.x*20.0-p.y*p.y*5.7);
	float glow = max(0.0,1.0-length(p));
	ALBEDO = lamp_color;
	ALPHA = road*(streak*0.47+glow*glow*0.18)*smoothstep(0.14,0.89,crest);
}
