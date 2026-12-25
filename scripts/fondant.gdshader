shader_type spatial;
render_mode diffuse_burley;
#include "res://scripts/palette.gdshaderinc"
uniform sampler2D sugar : repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 local;
varying flat float finish;

void vertex(){
	finish=UV2.x;
	local=VERTEX;
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment(){
	vec2 uv=vec2(local.x+.264*local.z,local.z+.583*local.y);
	float grain=texture(sugar,uv*6.43).r-.5;
	float weave=texture(sugar,vec2(local.x+local.z,local.y)*vec2(5.,12.)).g-.5;
	vec3 tone=COLOR.rgb;
	float rough=.63;
	float metal=.0;
	float rim=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),3.);
	if(finish==1.) {
		tone*=1.+.21*grain+.069*weave;
		rough+=.19*grain;
	}else if(finish==2.){
		tone*=.886+.248*weave+1.44*rim;
		rough=.375+.22*weave;
	}else if(finish==3.){
		tone*=.91+.29*grain;
	}else if(finish==4.){
		rough=.24;
	}else{
		metal=.76;
		rough=.293+.115*grain;
	}
	ALBEDO=tone;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=.325;
	EMISSION=tone*(.056+.14*metal);
}
