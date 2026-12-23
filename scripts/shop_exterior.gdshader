shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"

global uniform vec4 gas_sun;
uniform bool wet=false;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D suncloth : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D verdigris : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D spar_varnish : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D walnut : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D canvas_fibres : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D stone : source_color, repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 point;
varying vec3 axis;
varying vec3 local;
varying flat float finish;
varying flat float age;

void vertex(){
	local=VERTEX;
	axis=abs(NORMAL);
	finish=UV.x;
	age=mineral_hash(floor(MODEL_MATRIX[3].xz/23.));
	COLOR.rgb=art_color(COLOR.rgb);
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec2 p=axis.y>.63 ? point.xz : vec2(axis.x>.58 ? point.z : point.x,point.y);
	float footprint=max(length(dFdx(p)),length(dFdy(p)));
	float medium=1.-smoothstep(.018,.091,footprint);
	float detail=1.-smoothstep(.004,.028,footprint);
	float salt=mineral_field(p*2.52+age);
	float splash=(1.-smoothstep(.14,.71,local.y))*(.45+.64*salt);
	float overhang=(1.-smoothstep(1.97,2.18,local.y))*smoothstep(1.41,2.12,local.y);
	overhang*=1.-smoothstep(4.59,5.,local.z);
	float base=1.-smoothstep(.136,.223,local.y);
	float shade=(1.-.26*splash)*(1.-.53*base)*(1.-.56*overhang);
	float moisture=wet ? .28+.29*axis.y+.21*salt+.25*splash : 0.;
	float dusk=1.-smoothstep(.025,.65,gas_sun.w);
	vec3 dye=COLOR.rgb;
	float rough=.61;
	float metal=.0;
	if(finish>5.5){
		vec2 uv=vec2(local.x,local.y-local.z);
		vec3 fibre=texture(canvas_fibres,uv*2.67).rgb;
		float seam=abs(fract(local.x/.411+.5)-.5);
		float stitch=1.-smoothstep(.004,.011+footprint,abs(.411*(seam-.5)+.009));
		float shading=.82+.52*(fibre.r-.5)+.16*(fibre.g-.54)+.13*(fibre.b-.5);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 flax=texture(suncloth,uv*1.476).rgb-.5;
		shading+=.236*medium*flax.r+detail*(.127*flax.b+.21*flax.g);
#endif
		dye*=shading*(1.-.28*stitch*detail)*(.91+.09*salt);
		rough=.89;
	} else if(finish>4.5){
		// Honed limestone column, darkened around collars and footings.
		vec2 cut=vec2(p.x+.24*point.y,p.y);
		float grit=aggregate_relief(stone,cut*.78);
		float obscured=1.-smoothstep(.009,.097,min(abs(local.y-.38),abs(local.y-1.986)));
		dye*=.74+.79*grit+.19*salt-.17*obscured;
		rough=.77+.12*grit;
	} else if(finish>3.5){
		vec3 grain=texture(walnut,p*vec2(.823,1.89)).rgb;
		dye*=1.+.69*(grain.r-.5)-.29*grain.b;
		rough=.59+.26*grain.g;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 varnish=texture(spar_varnish,p*vec2(.78,1.68)+age).rgb;
		dye*=1.+detail*(.327*(varnish.r-.5)-.186*varnish.g);
		rough+=detail*(varnish.b-.19)*.16;
#endif
	} else if(finish>2.5){
		EMISSION=dye*(.094+1.43*dusk)*city_supply(point);
		rough=.32;
	} else {
		metal=finish>1.5 ? .69 : .106;
		rough=finish>1.5 ? .382 : .57;
		dye=mix(dye,vec3(dot(dye,vec3(.2126,.7152,.0722))),.138);
		dye*=.86+.16*salt;
		if(medium>.001){
			float wear=clamp(.29+.64*splash+.37*age,.14,1.);
			dye=metal_finish(dye,p,wear,metal,medium,rough);
			float edge=1.-smoothstep(.0027,.008,min(abs(local.y-2.295),abs(local.y-2.98)));
			rough-=edge*.072*detail;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		// Restrict the green bloom to warm bare metal.
			vec3 bloom=texture(verdigris,p*1.72+age).rgb;
			float brass=smoothstep(.025,.193,COLOR.r-COLOR.b)*step(.48,metal);
			float salts=brass*medium*bloom.r*(.31+.33*splash);
			dye=mix(dye,art_color(vec3(.224,.397,.349)),salts);
			dye*=1.+detail*(.205*(bloom.b-.5)-.128*bloom.g);
			rough+=.354*salts+detail*(.121*bloom.g-.064*edge);
#endif
		}
	}
	ALBEDO=dye*shade*(1.-.25*moisture);
	METALLIC=metal;
	SPECULAR=.34+.21*metal;
	ROUGHNESS=clamp(rough-.26*moisture,.16,.96);
	AO=clamp(shade,.32,1.);
}
