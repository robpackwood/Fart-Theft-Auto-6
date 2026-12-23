// The baked film is linear. A half-metre rolled-glass ripple should
// survive a wider shot than the dust trapped at the rubber seals.
uniform sampler2D glass_film : repeat_enable, filter_linear_mipmap_anisotropic;

vec3 glass_condition(vec2 at, vec2 margin, float wetness, float distance_m){
	float fade=1.-smoothstep(34.,102.,distance_m);
	vec3 film=texture(glass_film,at*vec2(.468,.526)).rgb;
	float sill=1.-smoothstep(.0,.18,margin.y);
	float edge=1.-smoothstep(.0,.064,min(margin.x,margin.y));
	float dust_film=film.b*(.066+.33*edge+.19*sill)*(1.-.57*wetness);
	float streak=film.g*(.08+.23*wetness);
	return fade*vec3((film.r-.5)*.021,dust_film+streak,edge);
}

vec3 pane_finish(vec3 light,vec3 film,vec3 sky){
	// Deposits scatter sky light at the edge of the pane even in shade.
	vec3 scatter=sky*.38+vec3(.049,.043,.038);
	return mix(light,scatter,film.y)*(1.-.41*film.z);
}
