shader_type spatial;
render_mode unshaded, shadows_disabled;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D finish_latex : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform vec4 hue : source_color;
void fragment() {
	vec3 n = normalize(NORMAL);
	float edge = 1.0-clamp(dot(n,VIEW),0.0,1.0);
	vec3 r = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float sky = smoothstep(-0.28,0.49,r.y);
	vec3 color = hue.rgb * (0.59+0.28*n.y+0.19*sky);
	color += hue.rgb * pow(edge,1.5) * 0.45;
	color += vec3(0.31,0.23,0.24)*edge*edge;
	float glint = dot(r,normalize(vec3(0.41,0.71,0.43)));
	color += vec3(1.0,0.93,0.85)*(smoothstep(0.96,0.99,glint)+0.50*pow(max(glint,0.0),9.0));
	ALBEDO = color;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 rubber=texture(finish_latex,UV*vec2(3.,1.)).rgb;
	float pulled=smoothstep(.59,.929,UV.y);
	ALBEDO*=1.+.125*(rubber.g-.5)+.099*pulled*(rubber.r-.5);
	ALBEDO+=hue.rgb*edge*.129*rubber.b;
#endif
}
