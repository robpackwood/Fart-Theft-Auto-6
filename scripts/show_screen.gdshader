shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D artwork: source_color, filter_linear_mipmap_anisotropic,repeat_disable;
void fragment(){
	// Let the individual LED cells merge at a distance.
	vec3 ink=texture(artwork,UV).rgb;
	vec2 cell=UV*vec2(316.0,129.0);
	float fill=1.0-smoothstep(0.13,0.59,length(fwidth(cell)));
	float matrix=smoothstep(0.28,0.51,max(abs(fract(cell.x)-0.5),abs(fract(cell.y)-0.5)));
	float sweep=smoothstep(0.925,1.0,cos(UV.y*4.0-UV.x*2.6+TIME*1.28));
	vec3 glow=textureLod(artwork,UV,5.6).rgb;
	ALBEDO=ink*(1.0-0.32*fill*matrix)+glow*0.085+vec3(0.13,0.16,0.24)*sweep*0.48;
}
