shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled, fog_disabled;
uniform vec4 tint:source_color;
uniform bool beam=false;
uniform bool halo=false;
uniform float power=1.0;
void vertex(){
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// The clip position must be defined on the non-billboard path too,
	// otherwise the searchlight cones and floor pools can collapse.
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX,1.0);
#endif
	if(halo){
		vec3 center=(VIEW_MATRIX*MODEL_MATRIX[3]).xyz;
		center.xy+=VERTEX.xy*length(MODEL_MATRIX[0].xyz);
		POSITION=PROJECTION_MATRIX*vec4(center,1.0);
	}
}
void fragment(){
	vec2 p=UV*2.0-1.0;
	float d=length(p);
	float falloff=1.0-smoothstep(0.0,0.98,d);
	float f=falloff*falloff;
	if(beam){
		float edge=clamp(abs(dot(normalize(NORMAL),VIEW)),0.0,1.0);
		f=UV.y*UV.y*edge*edge*0.45;
	}else if(halo){
		f=0.34*f+0.44*exp(-d*15.0)+exp(-abs(34.0*p.y))*falloff*0.37;
	}
	ALBEDO=tint.rgb+vec3(0.02,0.02,0.04);
	ALPHA=power*f*(0.86+0.14*sin(TIME*12.566));
}
