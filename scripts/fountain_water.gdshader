shader_type spatial;

uniform vec4 deep_color : source_color = vec4(0.09, 0.26, 0.31, 1.0);
uniform vec4 glint_color : source_color = vec4(0.66, 0.80, 0.78, 1.0);
uniform bool night = false;
uniform bool wet = false;
uniform vec2 spray_drift = vec2(0.0);
instance uniform bool wishing_basin = false;
instance uniform bool duck_wake_enabled = false;
instance uniform vec4 duck_wake_pose = vec4(0.0);
instance uniform vec3 night_glow = vec3(0.045, 0.23, 0.19);
instance uniform float overflow_impact_radius = 0.0;
varying vec2 basin_at;

void vertex() {
	basin_at = VERTEX.xz;
}

float rain_rings(vec2 at, float time) {
	vec2 cell = floor(at);
	vec2 local = fract(at) - 0.5;
	vec2 seed = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.54);
	float age = fract(time * 0.93 + seed.x);
	float radius = length(local - (seed - 0.5) * 0.20);
	return (1.0 - smoothstep(0.013, 0.041, abs(radius - age * 0.37))) * sin(age * PI) * (1.0 - smoothstep(0.40, 0.49, max(abs(local.x), abs(local.y))));
}

void fragment() {
	vec2 offset = basin_at / 3.5;
	float radius = length(offset);
	float rings = sin(64.0 * radius - TIME * 4.6);
	float crosswind = sin(49.0 * offset.x + 31.0 * offset.y + TIME * 1.8);
	float secondary = sin(13.0 * offset.x - 52.0 * offset.y - TIME * 2.8);
	float ripple = rings * 0.48 + crosswind * 0.30 + secondary * 0.22;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float crest = smoothstep(0.56, 0.96, ripple);
	if (wet) {
		float impacts = max(rain_rings(offset * 17.0, TIME), rain_rings(offset * 22.0 + vec2(2.35, 7.13), TIME + 0.46));
		crest = clamp(crest + impacts * 0.42, 0.0, 1.0);
	}
	float rim = smoothstep(0.28, 0.5, radius);
	float splash_distance = length(basin_at - spray_drift);
	float foam = (1.0 - smoothstep(0.43, 0.92, splash_distance))
		* smoothstep(0.25, 0.8, sin(splash_distance * 42.0 - TIME * 8.0 + ripple * 2.4));
	ALBEDO = mix(deep_color.rgb, glint_color.rgb, fresnel * 0.49 + crest * 0.28);
	if (wishing_basin) {
		vec2 coin_field = basin_at * 8.0 + vec2(ripple, crosswind) * 0.024;
		vec2 cell = floor(coin_field);
		float seed = fract(sin(dot(cell, vec2(53.1, 113.9))) * 4137.7);
		float edge = length(fract(coin_field) - vec2(0.35 + seed * 0.30, 0.51));
		float coin = (1.0 - smoothstep(0.095, 0.135, edge)) * step(0.90, seed);
		float stamp = smoothstep(0.070, 0.096, edge);
		vec3 alloy = mix(vec3(0.38, 0.25, 0.12), vec3(0.66, 0.53, 0.24), stamp);
		ALBEDO = mix(ALBEDO, alloy, coin * (1.0 - fresnel) * (0.56 - crest * 0.23));
	}
	ALBEDO = mix(ALBEDO, glint_color.rgb, foam * 0.27);
	if (overflow_impact_radius > 0.0) {
		vec2 from_center = abs(basin_at);
		vec2 impact = from_center.x > from_center.y ? vec2(overflow_impact_radius, 0.0) : vec2(0.0, overflow_impact_radius);
		float distance_to_impact = length(from_center - impact);
		float disturbed = 1.0 - smoothstep(0.035, 0.23, distance_to_impact);
		float splash_ring = smoothstep(0.38, 0.94, sin(distance_to_impact * 91.0 - TIME * 15.0));
		float splash_foam = (1.0 - smoothstep(0.014, 0.052, distance_to_impact)) * (0.67 + ripple * 0.27);
		ALBEDO = mix(ALBEDO, glint_color.rgb, max(splash_ring * disturbed * 0.38, splash_foam * 0.52));
	}
	if (duck_wake_enabled) {
		vec2 offset_from_duck = basin_at - duck_wake_pose.xy;
		vec2 direction = duck_wake_pose.zw;
		float behind = -dot(offset_from_duck, direction);
		float sideways = abs(dot(offset_from_duck, vec2(-direction.y, direction.x)));
		float banks = 1.0 - smoothstep(0.009, 0.032, abs(sideways - behind * 0.36));
		float wake = banks * smoothstep(0.08, 0.19, behind) * (1.0 - smoothstep(0.44, 0.60, behind));
		ALBEDO = mix(ALBEDO, glint_color.rgb, wake * 0.39);
	}
	EMISSION = night ? night_glow * (0.28 + crest * 0.47 + rim * 0.24) : vec3(0.0);
	ROUGHNESS = 0.13 + (1.0 - crest) * 0.14;
	METALLIC = 0.24;
}
