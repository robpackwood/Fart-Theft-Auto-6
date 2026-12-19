shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D metal : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D canvas : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D timber : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float clock;
uniform float dusk;
uniform float rain;
varying vec3 local;
varying vec3 world;
varying vec3 axis;
varying vec3 ink;
varying float distance_to_eye;
varying flat int piece;

void vertex(){
	piece=int(round(UV.x));
	local=VERTEX;
	axis=abs(NORMAL);
	ink=art_color(COLOR.rgb);
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	distance_to_eye=length(world-CAMERA_POSITION_WORLD);
	if(piece==14){
		float wave=sin(clock*3.2+.91*world.x+world.z*.69);
		float force=.058*wave+.038*sin(clock*6.7+world.z+world.y*3.9);
		VERTEX.z+=UV2.y*force;
		VERTEX.x+=UV2.y*force*.32;
		VERTEX.y+=UV2.y*.02*wave;
	}
}

void fragment(){
	vec2 uv=axis.y>.62?local.xz:(axis.x>.62?local.zy:local.xy);
	vec3 paint=ink;
	vec3 glow=vec3(0.);
	float grain=texture(metal,uv*.56).r;
	float breakup=texture(metal,uv*vec2(1.9,.244)).r;
	float near=1.-smoothstep(12.,53.,distance_to_eye);
	float warm=1.-smoothstep(1.6,4.4,world.y);
	float rough=.47;
	float alloy=.18;
	float bump=grain;
	if(piece==1||piece==14){
		float thread=texture(canvas,uv*1.7).r;
		float tuck=sin(uv.x*17.5+sin(uv.y*3.7));
		paint*=.94+.08*tuck+(thread-.46)*.41;
		bump=thread+.15*tuck;
		rough=.82;
		alloy=.0;
		glow=paint*dusk*.28;
	} else if(piece==2){
		paint*=.79+grain*.39;
		rough=.19+.28*grain;
		alloy=.81;
	} else if(piece==4){
		float knot=texture(timber,uv.yx*vec2(1.19,.238)).r;
		paint*=.74+knot*.93;
		bump=knot;
		rough=.66;
		alloy=.0;
	} else if(piece==12){
		float joint=abs(fract(local.z*5.37)-.5);
		float strip=floor(local.z*5.37);
		float nail=abs(fract(local.x*.47+strip*.391)-.5);
		float seam=smoothstep(.458,.5,max(joint,nail));
		float knot=texture(timber,uv.yx*vec2(1.46,.22)+vec2(strip*.039,strip*.42)).r;
		paint*=.78+knot*.91-.35*seam*near+.07*sin(strip*3.8);
		bump=knot-.53*seam;
		rough=.79;
		alloy=.0;
	} else if(piece==3 || piece==9){
		float dance=.5+.5*cos(2.3*clock+world.x*1.36+world.y);
		float light=piece==3?1.:.47+.53*smoothstep(.1,.62,dance);
		float fade=1.-smoothstep(83.,255.,distance_to_eye);
		glow=paint*light*(.36+dusk*1.52+fade*.18);
		alloy=.0;
		rough=.29;
	} else{
		float flake=smoothstep(.74,.94,.73*breakup+.49*grain);
		paint=mix(paint,vec3(.28,.24,.19),flake*.33);
		rough=.27+grain*.29;
	}
	vec2 local_row=vec2(abs(world.x-184.),abs(world.z+92.));
	float awning=smoothstep(4.3,6.5,local_row.x)*(1.-smoothstep(7.,10.,local_row.y));
	float wet=rain*(1.-awning)*.76;
	float bulbs=(1.-smoothstep(0.,4.,abs(local_row.x-4.83)))*warm;
	float splash=.5+.5*sin(.503*world.z+.76*world.x);
	vec3 reflected=mix(vec3(.74,.102,.039),vec3(.02,.34,.62),splash);
	glow+=dusk*(paint*.124+bulbs*reflected*(.107+.31*wet));
	ALBEDO=paint*(1.-wet*.18)*(.95+.13*breakup);
	EMISSION=glow;
	ROUGHNESS=clamp(rough*(1.-wet*.7),.12,.98);
	METALLIC=alloy;
	SPECULAR=.49;
	CLEARCOAT=.27*alloy+.54*wet;
	CLEARCOAT_ROUGHNESS=.23;
	if(!FRONT_FACING)NORMAL=-NORMAL;
	NORMAL=normalize(NORMAL-vec3(dFdx(bump),dFdy(bump),0.)*near*.143);
}
