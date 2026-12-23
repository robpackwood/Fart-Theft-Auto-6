shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

uniform sampler2D reflection:source_color,filter_linear,repeat_disable;
uniform float width=4.;

void fragment(){
	vec2 st=vec2(1.-UV.x,UV.y);
	float seam=abs(fract(st.x*3.+.5)-.5)*width/3.;
	float mm=1.-smoothstep(.001,.004,seam);
	float bevel=1.-smoothstep(.002,.008,seam);
	vec2 edge=min(st,1.-st)*vec2(width,1.841);
	vec3 silver=texture(reflection,st).rgb*vec3(.878,.945,.936);
	float fres=pow(1.-min(1.,abs(dot(NORMAL,VIEW))),3.);
	silver+=vec3(.017,.036,.045)*(.08+fres)+.093*bevel;
	silver*=.64+.36*smoothstep(0.,.026,min(edge.x,edge.y));
	ALBEDO=mix(silver,vec3(.024,.033,.027),.81*mm);
}
