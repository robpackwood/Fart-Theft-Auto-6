shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/bodywork.gdshaderinc"
#include "res://scripts/block_light.gdshaderinc"

uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform vec4 gas_sun;
varying vec3 position;

void vertex(){
	position=VERTEX;
	VERTEX=crush(VERTEX,false);
}

void fragment(){
	float role=floor(UV.x+.5);
	vec2 metal=position.xy+vec2(.36,.42)*position.z;
	float carbon=texture(grain,metal*3.1).b;
	float brush=texture(grain,vec2(metal.x+metal.y,UV.y)*vec2(8.3,21.1)).g;
	float bare=float(role==3. || role==6. || role==5.);
	float stain=smoothstep(.61,.88,carbon)*(.21+.27*brush);
	float edge=smoothstep(-.006,-.001,UV.y);
	vec3 tint=art_color(COLOR.rgb);
	float grit=(.71+.51*brush)*(1.-stain*(1.-edge));
	float gloss=bare*smoothstep(.187,.683,COLOR.g);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float blur=max(length(dFdx(ray)),length(dFdy(ray)));
	vec3 city=reflected_block(ray,blur,.098-.067*gloss,gas_sun.w);
	ALBEDO=tint*grit;
	METALLIC=.19+.66*gloss;
	ROUGHNESS=mix(.78,.224,gloss)+.08*stain-.088*edge+.156*(brush-.5);
	EMISSION=city*mix(vec3(.009),COLOR.rgb*.34,gloss)*grit;
}
