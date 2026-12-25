shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D walnut : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap_anisotropic;
uniform int plates=0;
global uniform vec4 gas_front;
varying vec3 at;
varying vec3 surface;

void vertex(){
	at=VERTEX;
	surface=MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment(){
	int part=int(UV2.x+.5);
	vec3 base=art_color(COLOR.rgb);
	vec3 axis=abs(normalize(surface));
	vec2 plane=axis.y>.61?at.xz:vec2(axis.x>axis.z?at.z:at.x,at.y);
	float rough=.46;
	float metal=.0;
	float coat=.0;
	vec3 grit=texture(grain,plane*1.71).rgb;
	if(plates<0){
		if(part==9){
			// Larger baked changes in colour track the surface.
			// Add the smaller pores and highlights only in close shots.
			vec3 detail=texture(grain,plane*vec2(6.17,4.85)).rgb;
			float crust=smoothstep(.29,.71,.57*grit.g+.43*detail.r);
			float crisp=smoothstep(.0,.16,base.r-base.b);
			base*=.95+.38*detail.g+.35*crust;
			base*=1.-.33*smoothstep(.53,.83,grit.r)*crisp;
			base*=vec3(1.075,1.118,1.032);
			rough=.34+.39*detail.r;
			coat=.095*(1.-crust);
		}else{
			rough=.205+.073*grit.g;
			coat=.29;
			if(part==4)metal=.81;
		}
	}else{
		float wet=clamp(gas_front.y,0.,1.);
		if(part==8 && abs(at.x)>.25){
			vec2 board=vec2(plane.y,plane.x)*vec2(1.31,3.7);
			vec3 ash=texture(walnut,board).rgb;
			base*=.54+.94*ash.r+.18*grit.g;
			coat=.21;
			rough=.35+.27*ash.g;
		}else if(part==8){
			rough=.8;
		}else if(part==4){
			// The tabletop is a 56 cm terrazzo disk. Saucer and caddy
			// contact patches sit in its own material, with no decals.
			vec3 chip=texture(grain,plane*2.82).rgb;
			base*=.82+.313*chip.g+.13*grit.b;
			base*=1.-.37*smoothstep(.58,.77,chip.r);
			float shade=.0;
			for(int i=0;i<2;i++){
				vec2 delta=at.xz-vec2(i==0?-.121:.121,.027);
				float d=length(delta);
				if(i<plates)shade+=(1.-smoothstep(.051,.122,d))*.64;
			}
			vec2 corner=max(vec2(.0),abs(at.xz-vec2(.0,-.20))-vec2(.102,.041));
			shade+=.69*(1.-smoothstep(.0,.029,length(corner)));
			base*=1.-min(.78,shade);
			rough=.39+.28*chip.r;
			coat=.113;
		}else{
			base*=.94+.14*grit.g;
			metal=part==1?.24:.74;
			coat=part==1?.24:.0;
			rough=(part==5?.27:.362)+.18*grit.g;
		}
		float damp=wet*(.17+.83*axis.y);
		base*=1.-.19*damp;
		rough-=.18*damp;
		coat+=.21*damp;
	}
	ALBEDO=base;
	METALLIC=metal;
	ROUGHNESS=clamp(rough,.126,.88);
	CLEARCOAT=coat;
	CLEARCOAT_ROUGHNESS=.4;
}
