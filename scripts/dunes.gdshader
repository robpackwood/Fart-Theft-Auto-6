shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"
uniform sampler2D fabric : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
void vertex() {
	local = VERTEX;
	COLOR.rgb = art_color(mix(INSTANCE_CUSTOM.rgb,COLOR.rgb,COLOR.a));
}
void fragment() {
	if(!FRONT_FACING){NORMAL=-NORMAL;}
	ALBEDO = COLOR.rgb*(vec3(0.86)+texture(fabric,local.xz*2.0).rgb*0.56);
	ROUGHNESS = 0.64;
}
