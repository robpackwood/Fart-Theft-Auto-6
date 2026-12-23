shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D stamp:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D paper:filter_linear_mipmap,repeat_enable;
varying vec2 grain;
varying float height;

void vertex(){
	COLOR.rgb=art_color(COLOR.rgb);
	grain=vec2(abs(NORMAL.z)>.7?VERTEX.x:VERTEX.z,VERTEX.y+VERTEX.z*.104)*4.13;
	height=VERTEX.y;
}

void fragment(){
	float pulp=texture(paper,grain).r-.5;
	float ink=0.;
	vec3 base=COLOR.rgb;
	if(UV.x>1.){
		vec2 uv=vec2(UV.x-2.,UV.y);
		ink=texture(stamp,uv).r;
		// Subtle crease just inside the scored side folds.
		float crease=smoothstep(.46,.49,abs(uv.x-.5));
		base=mix(base,art_color(vec3(.726,.079,.075)),ink)*(.99-.092*crease);
	}
	float lid=1.-smoothstep(.068,.109,height)*(1.-step(.11,height));
	ALBEDO=base*(.91+.09*lid+.099*pulp);
	ROUGHNESS=.62+.08*pulp-.14*ink;
	SPECULAR=.22+.19*ink;
}
