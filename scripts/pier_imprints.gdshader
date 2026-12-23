shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
#include "res://scripts/palette.gdshaderinc"
uniform sampler2D imprint : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D concrete : filter_linear_mipmap, repeat_enable;
global uniform vec4 gas_front;
uniform vec2 size_m;
uniform float clock;
uniform float life;
varying vec2 mark;
varying vec2 contact;
varying flat vec3 state;

void vertex(){
	float age=clock-(INSTANCE_CUSTOM.x*8.+INSTANCE_CUSTOM.y);
	float weight=(1.-smoothstep(life*.49,life,age))*(.789+.211*INSTANCE_CUSTOM.w);
	state=vec3(weight,INSTANCE_CUSTOM.z,INSTANCE_CUSTOM.w);
	mark=VERTEX.xz/size_m+.5;
	// The pier is horizontal. Grain stays in world space as the two
	// independent paths curve over it.
	contact=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	if(weight<.001)VERTEX=vec3(0.);
}

void fragment(){
	vec3 stamp=texture(imprint,mark).rgb;
	vec3 mixin=texture(concrete,contact*.493).rgb;
	float moisture=gas_front.y;
	float pigment=mix(stamp.r,stamp.g,state.y);
	pigment=mix(pigment,stamp.b,.34*moisture);
	float grit=clamp(.527+.84*mixin.r-.67*mixin.g,.132,1.);
	float distance_m=length(VERTEX);
	float spread=1.-smoothstep(19.,43.,distance_m);
	ALBEDO=art_color(vec3(.109,.096,.078));
	ALPHA=pigment*state.x*grit*spread*(.443+.139*moisture);
}
