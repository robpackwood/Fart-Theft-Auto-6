shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://scripts/palette.gdshaderinc"
uniform sampler2D walnut : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D canvas_fibres : repeat_enable, filter_linear_mipmap_anisotropic;
global uniform vec4 gas_air;
global uniform vec4 gas_front;
varying vec3 local;
varying vec3 axis;

void vertex(){
	local=VERTEX;
	axis=NORMAL;
	int slot=int(UV2.x+.5);
	vec3 tint=(slot==12 || slot==15)?INSTANCE_CUSTOM.rgb:vec3(1.);
	COLOR.rgb=art_color(COLOR.rgb*tint);
	if(slot>=11 && slot<=13 && VERTEX.y>1.68){
		// Every seam and its binding share the same radial constraint.
		float edge=smoothstep(1.04,1.415,length(local.xz));
		float panel=atan(local.z,local.x)*6.;
		float slack=sin(panel);
		float tip=1.-smoothstep(1.78,1.984,local.y);
		float pulse=gas_air.x*1921.+gas_air.y*1482.+dot(MODEL_MATRIX[3].xz,vec2(.8,.39));
		float phase=pulse+7.81*local.x+4.95*local.z;
		float beat=sin(phase)+.31*sin(1.73*phase);
		float tension=edge*slack*slack*(.009+.025*gas_air.z);
		VERTEX.y+=beat*tension*(1.+.37*tip);
		VERTEX.xz+=local.xz*(beat*tension*tip);
		NORMAL=normalize(NORMAL+vec3(-.9,.0,.43)*(tension*4.*cos(phase)));
	}
}

void fragment(){
	int slot=int(UV2.x+.5);
	vec3 n=FRONT_FACING?NORMAL:-NORMAL;
	vec3 c=COLOR.rgb;
	vec2 uv=abs(axis.y)>.53?local.xz:vec2(abs(axis.x)>.71?local.z:local.x,-local.y);
	vec3 yarn=texture(canvas_fibres,uv*vec2(3.364,4.863)).rgb;
	vec3 grain=texture(walnut,vec2((local.x+local.z)*4.,local.y*.639)).rgb;
	float rough=.73;
	float height=.09;
	float reflection=.0;
	if(slot>=11){
		float damp=clamp(gas_front.y,0.,1.);
		c*=.623+.476*yarn.r+.326*yarn.b;
		c*=1.-.269*damp;
		rough=.843-.18*damp;
		if(slot<14){
			BACKLIGHT=c*.462;
			float ribs=abs(sin(atan(local.z,local.x)*6.));
			c*=.832+.168*smoothstep(.0,.151,ribs);
		}else{
			height=.179;
			c*=.83+.18*smoothstep(.0,.018,local.y);
		}
	}else if(slot==8){
		c*=.51+1.129*grain.r;
		c*=.53+.47*smoothstep(.0,.187,local.y);
		yarn=grain;
		rough=.54;
	}else{
		height=.028;
		reflection=.79;
		rough=.279;
	}
	ALBEDO=c;
	METALLIC=reflection;
	ROUGHNESS=rough;
	NORMAL=normalize(n+vec3(yarn.rg-.5,.0)*height);
}
