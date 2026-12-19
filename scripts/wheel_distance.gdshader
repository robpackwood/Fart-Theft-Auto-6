shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/street_rims.gdshaderinc"
varying vec2 wheel;
void vertex() {
	wheel = VERTEX.xz / 0.33;
}
void fragment() {
	float face = 1.0 - smoothstep(0.56,0.64,length(wheel));
	ALBEDO = art_color(street_rim(wheel));
	ROUGHNESS = 0.8 - face*0.51;
	METALLIC = 0.53 * face;
}
