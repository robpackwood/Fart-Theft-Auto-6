shader_type spatial;

uniform bool wet = false;
uniform sampler2D aggregate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 world_at;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 dots = fract(UV * vec2(8.0, 6.0)) - 0.5;
	float radius = length(dots);
	float raised = 1.0 - smoothstep(0.28, 0.35, radius);
	float light_edge = raised * (0.4 - dots.x - dots.y);
	vec2 edge = min(UV, 1.0 - UV);
	float frame = smoothstep(0.018, 0.041, min(edge.x, edge.y));
	float grit = texture(aggregate, world_at * 3.6).r;
	float scuff = smoothstep(0.32, 0.65, texture(aggregate, world_at * 1.3).r);
	float border = 1.0 - smoothstep(0.006, 0.015, abs(min(edge.x, edge.y) - 0.046));
	float moisture = float(wet) * (1.0 - raised * 0.55);
	vec3 clay = mix(vec3(0.56, 0.29, 0.091), vec3(0.72, 0.44, 0.19), raised * scuff);
	ALBEDO = clay * (0.73 + grit * 0.23 + light_edge * 0.30)
		* mix(0.63, 1.0, frame) * (1.0 - moisture * 0.27 - border * 0.18);
	NORMAL_MAP = vec3(vec2(0.5) + dots * raised * frame * 0.75, 1.0);
	NORMAL_MAP_DEPTH = 0.55;
	ROUGHNESS = mix(0.87 - raised * scuff * 0.16, 0.43, moisture);
}
