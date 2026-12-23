#include "res://scripts/coated_metal.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
uniform bool wet = false;
#ifdef FIXED_PIGMENTS
varying flat vec3 pigment;
varying flat vec3 finish;
varying vec3 edge_distance;
varying flat vec3 half_size;
#else
uniform vec4 paint : source_color = vec4(0.24, 0.37, 0.37, 1.0);
uniform float paint_wear : hint_range(0.0, 1.0) = 1.0;
uniform float base_metallic : hint_range(0.0, 1.0) = 0.23;
#endif
uniform sampler2D surface_grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world_at;
varying vec3 world_normal;
varying vec2 plate_at;
varying float plate_front;

void vertex() {
#ifdef FIXED_PIGMENTS
	pigment = art_color(INSTANCE_CUSTOM.rgb);
	finish = COLOR.rgb;
	vec3 extent = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	edge_distance = VERTEX * extent;
	half_size = extent*0.5;
#endif
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	plate_at = VERTEX.xy + vec2(0.5);
	plate_front = abs(NORMAL.z);
}

#include "res://scripts/cartoon_light.gdshaderinc"

void fragment() {
#ifdef FIXED_PIGMENTS
	vec4 paint = vec4(pigment, 1.0);
	float paint_wear = finish.x;
	float base_metallic = finish.y;
	bool street_name_plate = finish.z > 0.5;
#endif
	vec3 facing = abs(normalize(world_normal));
	vec2 face = world_at.xy;
	if (facing.x > max(facing.y, facing.z)) {
		face = world_at.zy;
	} else if (facing.y > facing.z) {
		face = world_at.xz;
	}
	float speckle = texture(surface_grit, face * 3.8).r;
	float streak = texture(surface_grit, face * vec2(6.4, 0.95)).r;
	float flake = texture(surface_grit, face * 1.5 + vec2(0.29, 0.58)).r;
	float detail = 1.0 - smoothstep(0.006, 0.026, max(length(dFdx(face)), length(dFdy(face))));
	float base_wear = 1.0 - smoothstep(0.20, 0.42, world_at.y);
	float exposed = smoothstep(0.53, 0.72, flake + base_wear * 0.06) * (0.45 + 0.55 * detail) * paint_wear;
	float blister = smoothstep(0.43, 0.58, flake) * (1.0 - exposed) * detail * paint_wear;
	float dirt = streak * base_wear * 0.37 + streak * 0.10 * (1.0 - abs(world_normal.y));
	float water = wet ? 1.0 - exposed * 0.67 : 0.0;
	float runoff = smoothstep(0.40, 0.64, streak) * water * (1.0 - facing.y);
	vec3 corrosion = mix(vec3(0.095, 0.075, 0.062), vec3(0.22, 0.104, 0.048), speckle);
	ALBEDO = mix(paint.rgb * (0.93 + (speckle - 0.35) * detail * 0.38 - dirt - blister * 0.13), corrosion, exposed * 0.86);
	ALBEDO *= 1.0 - water * 0.13 - runoff * 0.10;
	if (shop_sign_lit && plate_front > 0.5 && world_normal.z > 0.5) {
		vec2 flare = vec2((plate_at.x - 0.5) * 1.13, (plate_at.y - 1.13) * 0.64);
		float spill = 1.0 - smoothstep(0.03, 0.58, length(flare));
		EMISSION = (ALBEDO * vec3(0.76, 0.50, 0.30) + vec3(0.025, 0.013, 0.005)) * spill * (0.38 + 0.62 * spill)*city_supply(world_at);
	}
	if (street_name_plate && plate_front > 0.5) {
		vec2 margin = min(plate_at, 1.0 - plate_at);
		float edge = min(margin.x * 7.55, margin.y);
		float rim = smoothstep(0.024, 0.035, edge) * (1.0 - smoothstep(0.061, 0.074, edge));
		vec2 rivet_at = vec2((abs(plate_at.x - 0.5) - 0.462) * 7.55, plate_at.y - 0.5);
		float rivet = 1.0 - smoothstep(0.036, 0.059, length(rivet_at));
		float reflective_border = rim * (0.88 + speckle * 0.12);
		ALBEDO = mix(ALBEDO, vec3(0.61, 0.69, 0.63), reflective_border);
		ALBEDO = mix(ALBEDO, vec3(0.32, 0.35, 0.34), rivet);
		EMISSION = vec3(0.07, 0.10, 0.08) * reflective_border;
	}
	if (license_plate) {
		vec2 margin = min(plate_at, 1.0 - plate_at);
		float edge = min(margin.x * 2.9, margin.y);
		float rim = 1.0 - smoothstep(0.013, 0.030, abs(edge - 0.052));
		ALBEDO = mix(ALBEDO, vec3(0.19, 0.23, 0.22), rim * 0.68);
		if (plate_light) {
			float falloff = mix(0.78, 1.18, clamp(plate_at.y, 0.0, 1.0));
			EMISSION = ALBEDO * vec3(0.39, 0.35, 0.29) * falloff;
		}
	}
	METALLIC = mix(base_metallic, 0.58, exposed);
	ROUGHNESS = 0.58 - max(0.0, base_metallic - 0.23) * 0.28 + dirt * 0.35 + blister * 0.12 - water * 0.18 - runoff * 0.10;
	if(!license_plate&&!plate_light&&!street_name_plate&&!bumper_rubber){
		float adjustment=.0;
		ALBEDO=metal_finish(ALBEDO,face,paint_wear,clamp(base_metallic*2.,.0,1.),detail,adjustment);
		ROUGHNESS=clamp(ROUGHNESS+adjustment,.144,.967);
	}
#ifdef FIXED_PIGMENTS
	// Narrow, worn folds in the stamped sheet metal. Filter the lip
	// at distance to avoid glitter on slender poles and screw heads.
	vec3 sides = half_size - abs(edge_distance);
	float edge = max(min(sides.x,sides.y),min(max(sides.x,sides.y),sides.z));
	float lip = (1.0-smoothstep(0.001,0.006,edge))*(1.0-smoothstep(0.006,0.022,fwidth(edge)));
	float scuff = lip*(0.26+0.63*speckle)*paint_wear;
	ALBEDO += vec3(0.15,0.14,0.125)*scuff + 0.04*lip;
	ALBEDO *= 1.0+(speckle-0.5)*0.21*detail;
	ROUGHNESS = clamp(ROUGHNESS - 0.20*scuff,0.17,0.95);
#endif
	if (bumper_rubber) {
		float lip = smoothstep(0.38, 0.47, abs(plate_at.y - 0.5)) * plate_front;
		float rib_position = plate_at.y * 5.0;
		float rib = (1.0 - smoothstep(0.09, 0.18 + fwidth(rib_position), abs(fract(rib_position) - 0.5))) * plate_front;
		float abrasion = smoothstep(0.35, 0.67, texture(surface_grit, face * vec2(1.7, 12.0)).r);
		ALBEDO = paint.rgb * (0.82 + speckle * 0.26 + lip * 0.23 - rib * 0.34);
		ALBEDO = mix(ALBEDO, vec3(0.15, 0.13, 0.105), abrasion * (0.20 + lip * 0.15));
		ALBEDO *= wet ? 0.76 : 1.0;
		METALLIC = 0.0;
		ROUGHNESS = (wet ? 0.53 : 0.87) + abrasion * 0.09;
	}
}
