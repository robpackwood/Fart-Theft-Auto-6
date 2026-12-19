uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

// Interleave two orientations of the lawn with real earth and leaf litter.
// The smaller, sharper tufts at each boundary hide the photographic tiling.
vec3 lawn_cover(sampler2D leafy, sampler2D leafy_normal, vec2 ground_at,
		vec2 drift, float bare_edge, out vec3 bump) {
	vec2 clump = cross_grain(ground_at);
	float shoots = mineral_field(ground_at*1.43);
	float dry = mineral_field(clump*0.41+drift*1.3);
	vec2 lawn = ground_at*0.42 + drift*0.34;
	vec2 patch = clump*0.62 - drift*0.38;
	float blend = smoothstep(0.26,0.75,dry+drift.x*0.63+0.21*(shoots-0.5));
	vec3 green = mix(texture(leafy,lawn).rgb,texture(leafy,patch).rgb,blend);
	bump = mix(texture(leafy_normal,lawn).rgb,unrotate_grain(texture(leafy_normal,patch).rgb),blend);
	vec3 loam = texture(soil,ground_at*0.35-drift*0.47).rgb;
	float sparse = 0.44*dry+0.46*shoots+0.39*drift.y+0.35*bare_edge;
	float earth = smoothstep(0.635,0.87,sparse+(0.5-bump.x)*0.29);
	float straw = smoothstep(0.31,0.82,0.32+drift.x+dry*0.39);
	green *= mix(vec3(0.62,1.01,0.84),vec3(1.06,1.0,0.69),straw);
	green *= 0.91+0.17*shoots+0.23*drift.y;
	return mix(green,loam,earth*0.91);
}
