shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/particle_volume.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"

varying flat vec4 parcel;
uniform bool night = false;

void vertex() {
	// The CPU advects each expanding parcel in world space, storing
	// opacity, phase, age and size in the MultiMesh custom data.
	parcel = INSTANCE_CUSTOM;
	mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX*facing;
	VERTEX.xy *= parcel.w;
}

void fragment() {
	vec2 d = UV-0.5;
	vec2 p = UV*2.6 + vec2(parcel.y,parcel.y*0.31 + parcel.z*1.66);
	float eddy = mineral_field(p);
	vec2 flow = vec2(eddy*0.64,eddy*0.61+parcel.z*0.37);
	float curl = mineral_field(p*2.4+flow);
	float detail = mineral_field(p*7.1+flow*3.4);
	float mist = (0.48*eddy + 0.32*curl + 0.20*detail);
	float dense = 1.0 - smoothstep(0.035,0.49,length(d)+0.27*(0.5-mist));
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 volume=volume_at(vec2(d.x*(fract(parcel.y)<.5?-1.:1.),d.y)+.5,parcel.z);
	dense=mix(dense,volume.r,.47);
	mist+=volume.b*.184+.22*(volume.g-.34);
#endif
	vec3 lit = mix(vec3(0.47,0.53,0.59),vec3(0.98,0.98,0.97),smoothstep(0.08,0.92,mist-d.y*0.75));
	ALBEDO = art_color(lit*(night?vec3(0.54,0.62,0.74):vec3(1.0)));
	ALPHA = parcel.x*dense*smoothstep(0.11,0.73,mist)*smoothstep(0.54,2.35,-VERTEX.z);
}
