shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
uniform bool wet=false;
uniform bool night=false;
varying vec3 world;
varying vec3 object;
varying vec3 orientation;
varying flat float finish;
varying float occlusion;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	object=VERTEX;
	orientation=MODEL_NORMAL_MATRIX*NORMAL;
	COLOR.rgb=art_color(COLOR.rgb);
	finish=UV.x;
	occlusion=UV.y;
}

void fragment(){
	vec3 n=normalize(orientation);
	vec3 a=abs(n);
	vec2 p=a.y>.57?world.xz:vec2(a.x>.64?world.z:world.x,-world.y);
	float pixel=max(length(dFdx(world)),length(dFdy(world)));
	float detail=1.-smoothstep(.007,.035,pixel);
	float damp=wet?.73+.253*max(.0,n.y):.0;
	AO=occlusion;
	if(finish>3.5){
		// Centre the optics around each original lamp, from any direction.
		bool overhead=object.y>2.;
		vec2 lens=overhead?(object.xz-vec2(.0,1.998))*vec2(10.,5.62):object.xz*vec2(14.,12.);
		float rim=length(lens*vec2(.5,.4));
		float optic=1.-smoothstep(.52,.87,rim);
		float band=smoothstep(.32,.49,max(abs(fract(lens.x)-.5),abs(fract(lens.y)-.5)));
		float bulb=1.-smoothstep(.112,.366,length(fract(lens)-.5));
		float fine=1.-smoothstep(.003,.019,pixel);
		float grooves=cos(rim*146.)*(1.-smoothstep(.0017,.006,pixel));
		float scatter=1.-smoothstep(.72,1.,rim);
		float voltage=lamp_supply(world.xz);
		float light=night?voltage:.0;
		vec3 warm=overhead?vec3(1.,.783,.485):vec3(1.,.648,.282);
		vec3 enamel=COLOR.rgb*(.642+.106*optic+.154*fine*(bulb-band)+.045*grooves);
		ALBEDO=enamel*(.39+.61*voltage)*(.72+.28*occlusion);
		float intensity=mix(1.83,.921+.43*optic+.277*scatter,fine);
		float matrix=.47*bulb-.57*band+.117*grooves;
		EMISSION=warm*(.047*voltage+light*(intensity+fine*matrix));
		ROUGHNESS=.25-.108*damp;
		SPECULAR=.48;
		METALLIC=.046;
	}else{
		float metal=finish<.5?.287:(finish<1.5?.073:(finish<2.5?.76:.62));
		float rough=finish<.5?.485:(finish<1.5?.774:(finish<2.5?.428:.372));
		float foot=1.-smoothstep(.15,.73,object.y);
		float wear=(.286+.43*foot)*(finish<1.5?.8:1.);
		vec3 paint=metal_finish(COLOR.rgb,p,wear,metal,detail,rough);
		ALBEDO=paint*(.62+.38*occlusion)*(1.-.14*damp-.135*foot);
		METALLIC=metal;
		ROUGHNESS=clamp(rough-.19*damp,.2,.94);
	}
}
