shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"
uniform bool night=false;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
	float r=length(pos.yz);
	float grain=sin(1900.*r)*(1.-smoothstep(.001,.005,fwidth(r)));
	float polish=smoothstep(.23,.74,COLOR.g);
	vec3 n=normalize(NORMAL);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float highlight=1.-smoothstep(.02,.21,abs(ray.y-.27));
	float glow=.09+.32*highlight+.27*smoothstep(.05,1.,ray.y);
	ALBEDO=art_color(COLOR.rgb)*(1.+.072*grain);
	METALLIC=.74;
	ROUGHNESS=.35-.16*polish+grain*.027;
	EMISSION=COLOR.rgb*glow*(night?.26:.93)*(.07+.76*polish);
}
