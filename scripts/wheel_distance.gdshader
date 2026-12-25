shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/street_rims.gdshaderinc"
OBJECT_VALUE float wheel_series OBJECT_SLOT(0) = 0.;
OBJECT_VALUE vec2 tread_state OBJECT_SLOT(2) = vec2(0.);
varying vec2 wheel;
void vertex() {
	wheel = VERTEX.xz / 0.33;
}
void fragment() {
	float face = 1.0 - smoothstep(0.56,0.64,length(wheel));
	ALBEDO = art_color(street_rim(wheel,wheel_series));
	ALBEDO=mix(ALBEDO,art_color(vec3(.43,.366,.297))*(1.-.51*tread_state.y),tread_state.x*(.243-.112*face));
	ROUGHNESS = 0.8 - face*0.51-.14*tread_state.y;
	METALLIC = 0.53 * face;
}
