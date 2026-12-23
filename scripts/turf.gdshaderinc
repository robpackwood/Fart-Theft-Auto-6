#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D blade_normals : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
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
	float earth = smoothstep(0.72,0.96,sparse+(0.5-bump.x)*0.29);
	float straw = smoothstep(0.31,0.82,0.32+drift.x+dry*0.39);
	green *= mix(vec3(0.39,0.98,0.53),vec3(0.72,0.90,0.44),straw);
	// Break up the short cut underneath the blades, including beyond their fade.
	float growth = mineral_field(ground_at*4.3+drift);
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Ground-level light between the individual grass meshes and around
	// the verge comes from the same folded blades at every distance.
	vec3 stubble=texture(blade_normals,ground_at*1.316+drift).rgb-vec3(.501,.501,.49);
	bump.xy+=stubble.xy*.426*(1.-earth);
	green*=1.+stubble.b*vec3(.583,.478,.253);
#endif
	green *= mix(0.72,1.19,growth);
	green *= 0.91+0.17*shoots+0.23*drift.y;
	return mix(green,loam,earth*0.91);
}
