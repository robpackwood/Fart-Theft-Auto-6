shader_type spatial;
render_mode diffuse_burley;
#include "res://scripts/palette.gdshaderinc"

uniform vec3 ganache : source_color = vec3(.435,.183,.093);
varying vec3 local;
varying flat float finish;

void vertex(){
	finish=round(UV2.x);
	local=VERTEX;
	// The cylindrical sides must stay smooth behind the rosettes. The
	// radial normal is identical on the 24, 44 and 80 sided meshes.
	// Blender's vertex occlusion is very dark under the piping. A
	// single shaded vertex otherwise stains the entire triangle below it.
	// Identify vanilla by hue even in shadow. Preserve the pink roses.
	if (finish==1. && COLOR.g>.86*COLOR.r) {
		bool vanilla=COLOR.g>.936*COLOR.r;
		COLOR.rgb=vanilla?vec3(1.,.967,.907):vec3(.98,.851,.642);
		if (vanilla && length(local.xz)>.34 && local.y>.015 && local.y<.284) {
			NORMAL=normalize(vec3(local.x,0.,local.z));
		}
	}
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment(){
	vec3 tone=COLOR.rgb;
	float rough=.58;
	float metal=.0;
	float bounce=.065;
	float rim=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),3.);
	if(finish==1.) {
		// A few shallow turns of the palette knife. Filter them before
		// they can shimmer as the wedding car drives away.
		float turn=local.y*268.+.36*sin(local.x*22.+local.z*14.);
		float swirl=sin(turn)*(1.-smoothstep(.7,2.8,fwidth(turn)));
		bool cream=tone.g>.60;
		tone*=1.+.013*swirl;
		rough=.63+.025*swirl;
		bounce=cream?.185:.12;
	}else if(finish==2.){
		// The board is below zero. Only the raised ribbon on each tier
		// gets tempered chocolate, leaving the plinth and gold edges intact.
		if(local.y>.022){
			tone=ganache*(.94+.14*smoothstep(.04,.09,local.y))+
				art_color(vec3(.39,.21,.12))*.28*rim;
			rough=.285;
			bounce=.17;
		}else{
			rough=.39;
		}
	}else if(finish==3.){
		rough=.68;
	}else if(finish==4.){
		rough=.24;
	}else{
		metal=.76;
		rough=.29;
	}
	ALBEDO=tone;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=.325;
	EMISSION=tone*(bounce+.14*metal);
}
