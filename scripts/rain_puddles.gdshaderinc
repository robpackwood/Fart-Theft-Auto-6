global uniform vec4 gas_front;
uniform float wetness=0.;
// World-space basins collect water where the aggregate dips. Two separate
// storm patterns keep the circles from appearing in a fixed lattice.
float standing_water(vec2 at_m, vec2 warp, float track, float verge, float chips, float footprint) {
	vec2 basin_uv = at_m*0.45 + warp*0.36;
	float depth = mineral_field(basin_uv)*0.64 + mineral_field(at_m*1.63-0.53*warp)*0.23;
	depth += 0.13*mineral_field(at_m*5.22) + 0.12*verge - 0.125*track + 0.095*chips;
	float feather = 0.014+min(0.12,footprint*0.62);
	// As runoff evaporates, retreat to the deeper pockets first. Keep
	// specular puddles inside a broader patch of dark, drying pavement.
	float shore=.52+.215*pow(1.-wetness,1.48);
	return smoothstep(shore-feather,shore+feather,depth);
}

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D impacts : filter_linear_mipmap, repeat_disable;
vec3 wave_slice(float frame,vec2 radial,float lod) {
	vec2 tile=vec2(mod(frame,6.),floor(frame/6.));
	return textureLod(impacts,(tile+.5+radial*1.91)/6.,lod).rgb-.5;
}
#endif

// XY holds the surface gradient. Z is a short-lived crest catching the sky.
vec3 impact_wave(vec2 st, float elapsed, float pixel) {
	vec2 index_at = floor(st);
	float key = mineral_hash(index_at);
	float cycle = elapsed*(1.45+0.82*key)+17.0*key;
	float phase_at = fract(cycle);
	vec2 centre = vec2(mineral_hash(index_at+floor(cycle)),mineral_hash(index_at.yx-floor(cycle)-38.0));
	vec2 radial = fract(st)-0.5-(centre-0.5)*0.49;
	// Wind advects the crest as a drop dissipates. Varying the phase
	// and size keeps adjacent splashes from reading as identical rings.
	radial+=vec2(.009,.016)*phase_at*gas_front.y;
	float d = length(radial);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	if(d>.246 || fract(key*41.379)<1.-gas_front.y)return vec3(.0);
	// Blend neighbouring stages. Use the world footprint for mip choice
	// so a transition between atlas rows never produces a false LOD spike.
	float step_at=phase_at*35.;
	float k=min(floor(step_at),34.);
	float lod=clamp(log2(max(.001,pixel)*324.),.0,3.);
	vec3 crest=mix(wave_slice(k,radial,lod),wave_slice(k+1.,radial,lod),step_at-k);
	float falloff=(1.-smoothstep(.199,.246,d))*(.54+.46*centre.y);
	return vec3(crest.x*2.48,-crest.y*2.48,max(.0,crest.b)*4.11)*falloff;
#else
	float wave_at = d-phase_at*(.215+.09*centre.x);
	float wave = cos(wave_at*(102.+29.*centre.y));
	float fade = (1.0-smoothstep(0.0,0.094,abs(wave_at)))*(1.0-smoothstep(0.48,1.0,phase_at));
	fade *= (.44+.56*centre.y)*smoothstep(0.0,0.043,phase_at)*(1.0-smoothstep(0.21,0.255,d));
	return vec3(radial/max(d,0.004)*wave, max(0.0,wave))*fade*step(1.0-gas_front.y,fract(key*41.379));
#endif
}

vec3 water_rings(vec2 at_m, float footprint, float coverage) {
	if (gas_front.y<0.01 || coverage<0.06 || footprint>0.085) return vec3(0.0);
	vec3 first = impact_wave(at_m*1.18,TIME,footprint*1.18);
	mat2 turn = mat2(vec2(.8,.6),vec2(-.6,.8));
	vec3 second = impact_wave(turn*at_m*1.83+vec2(1.6,27.1),TIME*0.86,footprint*1.83);
	second.xy=transpose(turn)*second.xy;
	return (first+second*0.71)*coverage*(1.0-smoothstep(0.013,0.085,footprint));
}

vec3 mirror_road(vec3 at_m, vec3 incident, vec3 plane_up, vec2 stones, vec3 waves, float coverage) {
	// A thin film scatters the reflections. Deep patches reflect the same
	// off-camera windows as the car paint, perturbed at moving wave crests.
	vec2 slope_at = stones*mix(0.53,0.041,coverage)+waves.xy*0.046;
	vec3 water_up = normalize(plane_up+vec3(slope_at.x,0.0,slope_at.y));
	vec3 reflected_ray = reflect(incident,water_up);
	float view_angle = 1.0-clamp(dot(-incident,water_up),0.0,1.0);
	float fresnel = 0.16 + 0.79*pow(view_angle,4.5);
	vec3 bounce = trace_city(at_m+plane_up*0.072,reflected_ray,mix(0.33,0.055,coverage));
	float water_glint = 0.31+fresnel*0.67;
	float film_glint = 0.055+fresnel*0.138;
	float spec = mix(film_glint,water_glint,coverage);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// In linear space leave room for screen-space reflections at the surface.
	// Reduce the proxy on smooth near water where the car and
	// pedestrian reflections are resolved. Retain it at grazing angles.
	spec *= mix(.48,.76,smoothstep(.32,.92,view_angle));
	bounce *= mix(vec3(.88,.935,1.),vec3(1.),coverage);
#endif
	return bounce*spec;
}
