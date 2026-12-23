// The same metres and grain scale are used across curbs, roads and plazas.
// Derivatives on the photo samplers keep aggregate stable at grazing angles.
float mineral_hash(vec2 cell) {
	vec3 k = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	k += dot(k, k.yzx + 33.33);
	return fract((k.x+k.y)*k.z);
}

float mineral_field(vec2 coord) {
	vec2 id = floor(coord);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(coord));
	return mix(mix(mineral_hash(id),mineral_hash(id+vec2(1,0)),f.x),
			mix(mineral_hash(id+vec2(0,1)),mineral_hash(id+vec2(1,1)),f.x),f.y);
}

// Use the coarsest level as a grey point. Tint applied below stays stable
// between the dark ribbed cement, salt-and-pepper asphalt and red brick.
float aggregate_relief(sampler2D stone_map, vec2 p) {
	float neutral=textureLod(stone_map,vec2(0.5),10.0).r;
	float relative=texture(stone_map,p).r/max(neutral,0.025);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	// Restore the contrast of the grain mask after sRGB texture decoding.
	relative = sqrt(relative);
#endif
	return clamp(relative-1.0,-0.36,0.54);
}
