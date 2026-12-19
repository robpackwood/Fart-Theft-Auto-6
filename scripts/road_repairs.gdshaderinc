// Keep cuts in the asphalt and missing paint in the same world-space positions.
vec2 utility_trench(vec2 from_center, float seed, float breakup) {
	vec2 trench = seed < 0.5 ? from_center.yx : from_center;
	float distance_to_cut = abs(trench.y - mix(5.7, 8.3, seed) - breakup * 0.025);
	float length_mask = 1.0 - smoothstep(3.75, 4.5, abs(trench.x + 0.13));
	float mask = length_mask * step(0.63, abs(seed * 2.0 - 1.0));
	float fill = 1.0 - smoothstep(0.21, 0.25, distance_to_cut);
	float seal = 1.0 - smoothstep(0.007, 0.038, abs(distance_to_cut - 0.23));
	return vec2(fill, seal) * mask;
}
