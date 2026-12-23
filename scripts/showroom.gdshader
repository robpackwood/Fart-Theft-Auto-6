shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D finish_polished_floor : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
#include "res://scripts/palette.gdshaderinc"
varying vec3 point;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float r=length(point.xz);
	vec2 f=fract(point.xz*.72);
	vec2 lines=1.-smoothstep(vec2(0.),vec2(.009)+fwidth(point.xz)*.6,abs(f-.5));
	float rails=1.-smoothstep(.002,.012,abs(r-3.41));
	float edge=1.-smoothstep(.004,.021,abs(r-3.28));
	float glow=exp(-abs(r-3.28)*2.8);
	vec3 floor_color=mix(vec3(.23,.29,.38),vec3(.051,.083,.165),smoothstep(1.,7.,r));
	float occlusion=smoothstep(.56,1.62,length(point.xz*vec2(.88,.419)));
	vec3 paint=mix(vec3(.021,.036,.067),floor_color,occlusion);
	paint+=.053*(lines.x+lines.y)*occlusion*(1.-smoothstep(3.,12.,r));
	paint+=vec3(.064,.84,.84)*(.39*rails+edge+.22*glow);
	ALBEDO=art_color(paint);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 buff=texture(finish_polished_floor,point.xz*1.23).rgb;
	float wear=smoothstep(1.,2.41,r)*(1.-smoothstep(2.87,3.17,r));
	ALBEDO*=1.+.143*(buff.r-.486)-.227*(1.-buff.g)-.316*wear*buff.b;
#endif
	ALPHA=.88+.12*smoothstep(3.,7.,r);
}
