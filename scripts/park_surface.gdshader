shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/street_shadows.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"
#include "res://scripts/ground_weather.gdshaderinc"
#include "res://scripts/turf.gdshaderinc"
uniform bool grass = false;
uniform bool wet = false;
#include "res://scripts/surface_relief.gdshaderinc"
uniform sampler2D paving_height : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paving_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paving : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paving_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
OBJECT_VALUE bool plaza_pattern = false;
OBJECT_VALUE vec3 plaza_inlay = vec3(1.0);
varying vec3 axis;
varying vec3 world;
varying vec2 ground;
varying vec2 plaza_center;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	axis=abs(MODEL_NORMAL_MATRIX*NORMAL);
	ground=world.xz;
	plaza_center = MODEL_MATRIX[3].xz;
}

float hash_at(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 drift = ground_drift(ground);
	float damp = wet ? smoothstep(0.12,0.73,mineral_field(ground*0.83)+0.32*drift.y) : 0.0;
	if (grass) {
		vec2 offset = abs(ground-plaza_center);
		float border = smoothstep(1.48,1.78,max(offset.x,offset.y));
		vec3 blades;
		vec3 cover = lawn_cover(paving,paving_normal,ground,drift,border,blades);
		float dew = damp*smoothstep(0.58,0.88,blades.r);
		ALBEDO = cover*street_shadow(ground)*(1.0-0.20*damp+0.13*dew);
		NORMAL_MAP = blades;
		NORMAL_MAP_DEPTH = 0.76;
		ROUGHNESS = 0.96-0.25*damp-0.18*dew;
		AO = 1.0-0.11*border;
	} else {
		if(axis.y<.53){
			// Continue the aggregate down the vertical face of the edging.
			// Projecting only from above stretched it into vertical stripes.
			vec2 trim=vec2(axis.x>.5?world.z:world.x,world.y);
			vec3 finish=texture(paving,trim*.389).rgb;
			float seam=1.-smoothstep(.003,.017,abs(fract(trim.x*1.56)-.5));
			vec3 ledge=vec3(.126,.109,.089)*(.61+1.273*finish);
			ALBEDO=ledge*(.578+.42*smoothstep(.121,.25,trim.y))*(1.-seam*.49);
			ROUGHNESS=.869-.277*damp;
			NORMAL_MAP=texture(paving_normal,trim*.389).rgb;
			NORMAL_MAP_DEPTH=.576;
		}else{
		vec2 tile = ground * 2.0;
		tile.x += mod(floor(tile.y), 2.0) * 0.5;
		vec2 edge = abs(fract(tile) - 0.5);
		float joint = smoothstep(0.446, 0.477, max(edge.x, edge.y));
		if (plaza_pattern) {
			vec2 to_joint = (0.5 - edge) * 0.5;
			float joint_distance = min(to_joint.x, to_joint.y);
			float feather = clamp(fwidth(joint_distance) * 0.5, 0.001, 0.012);
			joint = 1.0 - smoothstep(max(0.0, 0.004 - feather), 0.004 + feather, joint_distance);
		}
		float detail = 1.0 - smoothstep(0.018, 0.14, length(fwidth(ground)));
		joint = mix(0.052, joint, detail);
		float variation = mix(0.5, hash_at(floor(tile)), 0.33 + 0.67 * detail);
		vec3 grit = texture(paving,cross_grain(ground)*0.76-drift*0.14).rgb;
		vec3 stone = (vec3(0.54, 0.47, 0.42) + grit * 0.18) * (0.91 + variation * 0.16);
		stone *= cement_tint(floor(ground/23.0),variation);
		if (plaza_pattern) {
			vec2 offset = ground - plaza_center;
			float ring = abs(length(offset) - 2.28);
			float path_edge = abs(min(abs(offset.x), abs(offset.y)) - 1.04);
			float paving_band = min(ring, path_edge);
			float inlay = 1.0 - smoothstep(0.065, 0.09, paving_band);
			stone = mix(stone, mix(stone * 0.78, plaza_inlay * 0.66, 0.54), inlay * 0.84);
		}
		vec3 scan;
		vec2 stone_uv = scan_surface(paving_height,paving_arm,(ground+drift*0.36)*0.185,
			floor_slope(CAMERA_POSITION_WORLD-vec3(ground.x,0.16,ground.y)),
			vec3(0.802,0.508,0.654),vec3(1.12,3.5,1.1),0.0035,scan);
		float grain=aggregate_relief(paving,stone_uv);
		vec2 block_edge=fract(tile)-0.5;
		float bevel=smoothstep(0.397,0.45,max(edge.x,edge.y))*(1.0-joint)*detail;
		stone*=0.76+0.23*mineral_field(ground*1.66)+variation*0.22+grain*1.09;
		stone+=bevel*0.12*sign(edge.x>edge.y ? block_edge.x : block_edge.y);
		float moss = smoothstep(0.56, 0.92, variation+drift.y*0.71+joint*0.18)*joint;
		stone = mix(stone, vec3(0.15, 0.19, 0.10), moss * 0.47);
		vec3 mortar = plaza_pattern ? vec3(0.19, 0.17, 0.14) : vec3(0.096, 0.088, 0.073);
		ALBEDO = mix(stone, mortar, joint * 0.82);
		ALBEDO *= street_shadow(ground) * (1.0 - damp*0.30);
		NORMAL_MAP = texture(paving_normal, stone_uv).rgb;
		NORMAL_MAP_DEPTH = mix(0.52, 0.24, damp);
		ROUGHNESS = mix(0.81, 0.42, damp) + moss * 0.1;
		ALBEDO = art_color(ALBEDO)*(1.0+0.42*scan.r+0.22*scan.b);
		ROUGHNESS = clamp(ROUGHNESS+scan.g-0.12*scan.b,0.23,0.99);
		AO = clamp(1.0+min(0.0,scan.r)-joint*0.17,0.53,1.0);
		}
	}
}
