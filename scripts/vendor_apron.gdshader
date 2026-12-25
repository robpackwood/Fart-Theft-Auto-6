shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D twill : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 dye : source_color = vec3(.24,.29,.33);
global uniform vec4 gas_sun;
global uniform vec4 gas_front;

void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	vec3 weave=texture(twill,UV*1.76).rgb;
	int kind=int(UV2.x+.5);
	bool iron=kind==5 || kind==6;
	vec3 pigment=art_color(COLOR.rgb);
	float rough=iron?.277:.58;
	if(kind==11){
		bool denim=COLOR.b>COLOR.r;
		if(denim){
			pigment=dye*pow(COLOR.b/.275,1.8);
			vec2 grain=UV*vec2(450.,430.);
			float diagonal=grain.y+.5*grain.x;
			pigment*=.83+.33*weave.r+.044*sin(diagonal)*(1.-smoothstep(.5,3.,fwidth(diagonal)));
		}else{
			pigment*=.76+.46*weave.g;
		}
		rough=denim?.806:.571;
		rough-=.141*gas_front.y;
	}
	ALBEDO=pigment;
	METALLIC=iron?.76:.0;
	ROUGHNESS=rough;
	EMISSION=pigment*mix(.218,.046,gas_sun.w);
	if(iron)EMISSION+=vec3(.088,.072,.049);
}
