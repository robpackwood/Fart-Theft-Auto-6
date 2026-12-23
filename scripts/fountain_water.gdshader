shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D finish_basin_light : repeat_enable,filter_linear_mipmap_anisotropic;
#endif

uniform vec4 deep_color : source_color = vec4(0.09, 0.26, 0.31, 1.0);
uniform vec4 glint_color : source_color = vec4(0.66, 0.80, 0.78, 1.0);
uniform bool night = false;
uniform bool wet = false;
uniform vec2 spray_drift = vec2(0.0);
OBJECT_VALUE bool wishing_basin = false;
OBJECT_VALUE bool duck_wake_enabled = false;
OBJECT_VALUE vec4 pair_a=vec4(4.);
OBJECT_VALUE vec4 pair_b=vec4(4.);
OBJECT_VALUE vec4 pair_c=vec4(4.);
OBJECT_VALUE vec4 duck_wake_pose = vec4(0.0);
OBJECT_VALUE vec3 night_glow = vec3(0.045, 0.23, 0.19);
OBJECT_VALUE float overflow_impact_radius = 0.0;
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

vec2 hatchlings(vec2 d){
	float radius=length(d);
	float shadow=1.-smoothstep(.052,.197,radius);
	float wake=sin(radius*64.-TIME*5.)*smoothstep(.091,.14,radius)*(1.-smoothstep(.153,.279,radius));
	return vec2(shadow,wake);
}

void fragment() {
	vec2 offset = basin_at / 3.5;
	float radius = length(offset);
	float rings = sin(64.0 * radius - TIME * 4.6);
	float crosswind = sin(49.0 * offset.x + 31.0 * offset.y + TIME * 1.8);
	float secondary = sin(13.0 * offset.x - 52.0 * offset.y - TIME * 2.8);
	float ripple = rings * 0.48 + crosswind * 0.30 + secondary * 0.22;
	// Let reflected sky and windows bend at the crests. The short wind
	// ripples fade before their wavelength falls below the pixel spacing.
	float fine=1.-smoothstep(.006,.025,length(fwidth(basin_at)));
	vec2 circular=offset/max(.045,radius);
	vec2 normal_offset=circular*.044*cos(64.*radius-TIME*4.6);
	normal_offset+=vec2(crosswind,secondary)*.024;
	normal_offset+=sin(basin_at*vec2(117.,86.)+basin_at.yx*vec2(31.,-43.)+vec2(-3.,4.)*TIME+2.3*ripple)*fine*.012;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(normal_offset.x,0.,normal_offset.y));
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
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec2 floor_at=basin_at*.62+.019*normal_offset;
	vec3 lens=texture(finish_basin_light,floor_at+TIME*vec2(.029,.023)).rgb;
	vec2 focus_at=floor_at.yx+(lens.rg-.5)*.072-TIME*vec2(.026,.019);
	float focus=texture(finish_basin_light,focus_at).b*lens.b;
	ALBEDO+=glint_color.rgb*focus*.312*(1.-fresnel)*fine;
	ALBEDO*=1.+fine*.118*(lens.g-.5);
#endif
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
		vec2 birds=hatchlings(basin_at-pair_a.xy)+hatchlings(basin_at-pair_a.zw);
		birds+=hatchlings(basin_at-pair_b.xy)+hatchlings(basin_at-pair_b.zw);
		birds+=hatchlings(basin_at-pair_c.xy)+hatchlings(basin_at-pair_c.zw);
		float hull=length(vec2(behind*.64,sideways));
		float shade=1.-smoothstep(.047,.19,hull);
		float contact=sin(77.*hull-TIME*6.+crosswind)*smoothstep(.09,.122,hull)*(1.-smoothstep(.13,.26,hull));
		vec2 slope=circular*birds.y*.074+offset_from_duck/max(.087,hull)*.038*contact+direction*.048*wake;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(slope.x,0.,slope.y));
		ALBEDO*=1.-.61*clamp(birds.x+shade,.0,1.);
		ALBEDO+=glint_color.rgb*max(0.,contact)*.096;
		ALBEDO = mix(ALBEDO, glint_color.rgb, clamp(wake*.39+birds.y*.071,-.064,.47));
	}
	EMISSION = night ? night_glow * (0.28 + crest * 0.47 + rim * 0.24) : vec3(0.0);
	ROUGHNESS = 0.13 + (1.0 - crest) * 0.14;
	METALLIC = 0.24;
}
