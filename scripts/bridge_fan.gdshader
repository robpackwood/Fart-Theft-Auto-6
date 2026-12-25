shader_type spatial;
render_mode cull_disabled, depth_draw_never;

#include "res://scripts/bridge_insert.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"

uniform sampler2DArray iron : repeat_disable, filter_linear_mipmap_anisotropic;
global uniform vec4 gas_sun;
global uniform vec4 gas_front;
varying flat float cover;
varying flat float power;

void vertex(){
	cover=insert_mix(MODELVIEW_MATRIX,PROJECTION_MATRIX,VIEWPORT_SIZE.y);
	if(cover<=.0)VERTEX=vec3(.0);
	power=lamp_supply(MODEL_MATRIX[3].xz);
}

void fragment(){
	vec4 page=texture(iron,vec3(UV.x,1.-UV.y,0.));
	NORMAL=dot(NORMAL,VIEW)<0.?-NORMAL:NORMAL;
	float facing=clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 pigment=(page.r*vec3(.184,.33,.422)+page.g*vec3(.955,.745,.412)+page.b*vec3(1.,.586,.221))/max(.003,page.a);
	float brass=page.g/max(page.a,.003);
	float wet=gas_front.y;
	ALBEDO=art_color(pigment)*(.847-.21*wet);
	METALLIC=.19+.37*brass;
	ROUGHNESS=.56-.143*brass-.131*wet;
	float night=1.-smoothstep(.021,.48,gas_sun.w);
	EMISSION=power*night*art_color(vec3(1.,.586,.221))*1.161*page.b/max(.003,page.a);
	ALPHA=clamp(page.a*cover*(1.+.34*pow(1.-facing,2.)),.0,1.);
}
