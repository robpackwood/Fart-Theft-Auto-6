shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D finish_calcification : repeat_enable,filter_linear_mipmap_anisotropic;
#endif

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap;
uniform bool wet = false;
OBJECT_VALUE bool basin_masonry = false;
OBJECT_VALUE bool coping_joints = false;
OBJECT_VALUE vec3 basin_glaze = vec3(0.2);
varying vec3 local_at;
varying vec3 local_normal;

void vertex() {
	local_at = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	vec3 p = local_at * 2.1;
	vec3 n = abs(normalize(local_normal));
	vec3 weight = n * n;
	vec3 grit = texture(stone, p.zy).rgb * weight.x
		+ texture(stone, p.xz).rgb * weight.y
		+ texture(stone, p.xy).rgb * weight.z;
	float streak = smoothstep(0.30, 0.70, sin(p.x * 10.0 + p.z * 11.0) * 0.5 + 0.5);
	float stain = (1.0 - weight.y) * streak * 0.29;
	ALBEDO = mix(grit * vec3(0.77, 0.79, 0.73), vec3(0.12, 0.16, 0.085), stain);
	float glazed = 0.0;
	if (basin_masonry && weight.y < 0.96) {
		float course = (local_at.y + 0.22) / 0.205;
		float course_edge = abs(fract(course + 0.5) - 0.5);
		float angle = atan(local_at.z, local_at.x);
		float segment = angle * 3.8197186 + mod(floor(course), 2.0) * 0.5;
		float segment_edge = abs(fract(segment + 0.5) - 0.5);
		float mortar = 1.0 - smoothstep(0.012, 0.043, min(course_edge, segment_edge));
		float shade = 0.95 + 0.09 * sin(floor(segment + 0.5) * PI * 0.5 + floor(course) * 2.0);
		ALBEDO *= mix(1.0, shade * (1.0 - mortar * 0.39), 1.0 - weight.y);
		float band = 1.0 - smoothstep(0.027, 0.032, abs(local_at.y - 0.122));
		float mosaic = abs(fract(angle * 15.2788745 + 0.5) - 0.5);
		float grout = smoothstep(0.43, 0.49, mosaic);
		glazed = band * (1.0 - weight.y);
		ALBEDO = mix(ALBEDO, basin_glaze * (0.76 + grit.g * 0.44) * (1.0 - grout * 0.61), glazed);
	}
	if (coping_joints) {
		float segment = atan(local_at.z, local_at.x) * (24.0 / TAU);
		float joint_distance = abs(fract(segment + 0.5) - 0.5);
		float joint = 1.0 - smoothstep(0.007, 0.023, joint_distance);
		float shade = 0.96 + 0.10 * cos(floor(segment) * TAU * (7.0 / 24.0));
		vec3 worn_limestone = mix(ALBEDO, vec3(0.42, 0.40, 0.34), 0.30);
		ALBEDO = worn_limestone * shade * (1.0 - 0.53 * joint);
	}
	float surface_wetness = wet ? mix(0.42, 0.89, weight.y) : stain * 0.35;
	ALBEDO *= 1.0 - surface_wetness * 0.27;
	ROUGHNESS = mix(mix(0.78 + stain * 0.17, 0.36, glazed), 0.28, surface_wetness);
	SPECULAR = mix(0.32, 0.52, surface_wetness);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 lime=texture(finish_calcification,vec2(p.x+.537*p.z,p.y+.167*p.z)).rgb;
	float scale=lime.r*(.27+.73*lime.g)*(1.-.75*surface_wetness);
	ALBEDO=mix(ALBEDO,vec3(.544,.471,.39),.29*scale);
	ALBEDO*=1.+.214*(lime.b-.5)*glazed;
	ROUGHNESS=clamp(ROUGHNESS+.13*scale-.09*(lime.b-.5)*glazed,.17,.97);
#endif
}
