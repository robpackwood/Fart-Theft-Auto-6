// The baked film is linear. A half-metre rolled-glass ripple should
// survive a wider shot than the dust trapped at the rubber seals.
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D rain_tracks : repeat_enable, filter_linear_mipmap_anisotropic;
#endif
#include "res://scripts/building_layers.gdshaderinc"
#ifndef PACKED_BUILDING
uniform sampler2D glass_film : repeat_enable, filter_linear_mipmap_anisotropic;
#endif

vec3 glass_condition(vec2 at, vec2 margin, float wetness, float distance_m){
	float fade=1.-smoothstep(34.,102.,distance_m);
	vec3 film=building_sample(glass_film,at*vec2(.468,.526)).rgb;
	float sill=1.-smoothstep(.0,.18,margin.y);
	float edge=1.-smoothstep(.0,.064,min(margin.x,margin.y));
	float dust_film=film.b*(.066+.33*edge+.19*sill)*(1.-.57*wetness);
	float streak=film.g*(.08+.23*wetness);
	float warp=(film.r-.5)*.021;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec2 coord=at*vec2(2.27,1.52);
	vec2 dx=dFdx(coord),dy=dFdy(coord);
	float near_glass=1.-smoothstep(7.,27.,distance_m);
	if(near_glass>.0){
		vec3 run=textureGrad(rain_tracks,coord,dx,dy).rgb;
		float film_depth=wetness*near_glass;
		warp+=film_depth*(.016*(run.r-.182)+.031*(run.g-.072));
		streak+=film_depth*(.095*run.r+.153*run.g);
		dust_film*=1.+near_glass*(run.b-.5)*(.96+.53*edge);
	}
#endif
	return fade*vec3(warp,dust_film+streak,edge);
}

vec3 pane_finish(vec3 light,vec3 film,vec3 sky){
	// Deposits scatter sky light at the edge of the pane even in shade.
	vec3 scatter=sky*.38+vec3(.049,.043,.038);
	return mix(light,scatter,film.y)*(1.-.41*film.z);
}
