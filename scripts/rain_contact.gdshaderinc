global uniform vec4 gas_front;
// World-space basins collect water where the aggregate dips. Two separate
// storm patterns keep the circles from appearing in a fixed lattice.
float basin_water(vec2 at_m, vec2 warp, float track, float verge, float chips, float footprint, float film) {
	vec2 basin_uv = at_m*0.45 + warp*0.36;
	float depth = mineral_field(basin_uv)*0.64 + mineral_field(at_m*1.63-0.53*warp)*0.23;
	depth += 0.13*mineral_field(at_m*5.22) + 0.12*verge - 0.125*track + 0.095*chips;
	float feather = 0.014+min(0.12,footprint*0.62);
	// As runoff evaporates, retreat to the deeper pockets first. Keep
	// specular puddles inside a broader patch of dark, drying pavement.
	float shore=.52+.215*pow(1.-clamp(film,.0,1.),1.48);
	return smoothstep(shore-feather,shore+feather,depth);
}

#include "res://scripts/impact_rings.gdshaderinc"

vec3 water_rings(vec2 at_m, float footprint, float coverage) {
	return rain_pattern(at_m,footprint,coverage,TIME);
}
