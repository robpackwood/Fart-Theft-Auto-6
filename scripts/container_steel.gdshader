shader_type spatial;

uniform vec4 paint : source_color;
uniform bool wet = false;
uniform sampler2D surface_grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world_at;
varying vec3 world_normal;
varying vec3 panel_at;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	panel_at = VERTEX;
}

void fragment() {
	vec3 face = normalize(world_normal);
	vec3 rib_axis = abs(face.x) > 0.5 ? vec3(0, 0, 1) : vec3(1, 0, 0);
	vec2 p = vec2(dot(rib_axis, world_at), world_at.y);
	float phase = p.x * 26.0;
	float wall = 1.0 - abs(face.y);
	float rib_detail = 1.0 - smoothstep(0.45, 1.7, fwidth(phase));
	float ridge = cos(phase);
	float rib = mix(0.42, smoothstep(-0.2, 0.65, ridge), rib_detail) * wall;
	float run = sin(p.x * 71.0 + sin(p.x * 8.0)) * 0.42 + sin(p.x * 21.0 + p.y * 2.18) * 0.58;
	float drainage = 0.19 * sin(p.x * 34.0 + sin(p.x * 3.0)) + 0.18 * sin(p.y * 7.3);
	float rust = smoothstep(0.50, 1.20, run + drainage);
	float foot_wear = wall * (1.0 - smoothstep(0.02, 0.25, panel_at.y + 0.5));
	vec2 texture_at = mix(p, world_at.xz, abs(face.y));
	float grit = texture(surface_grit, texture_at * 2.9).r;
	float streak = texture(surface_grit, p * vec2(3.5, 0.41)).r;
	float runoff = wall * smoothstep(0.27, 0.57, streak) * (0.35 + 0.65 * foot_wear);
	float chips = smoothstep(0.77, 1.12, run + foot_wear * 0.36) * wall * rib_detail;
	rust = max(rust, smoothstep(0.34, 0.60, grit + runoff * 0.28) * (0.19 + 0.53 * foot_wear));
	float moisture = wet ? max(abs(face.y) * (0.62 + grit * 0.38), wall * (0.27 + runoff * 0.66)) : 0.0;
	vec3 corrugated = normalize(face + rib_axis * sin(phase) * smoothstep(-0.55, 0.15, ridge) * wall * rib_detail * 0.54);
	NORMAL = normalize(mat3(VIEW_MATRIX) * corrugated);
	ALBEDO = mix(paint.rgb * (0.70 + rib * 0.35 + grit * 0.16 - runoff * 0.17), vec3(0.22, 0.096, 0.047), rust * 0.61);
	ALBEDO = mix(ALBEDO, vec3(0.11, 0.096, 0.083), chips * 0.55) * (1.0 - moisture * 0.19);
	METALLIC = mix(0.42, 0.12, rust);
	ROUGHNESS = 0.57 + rust * 0.30 - moisture * (0.25 - rust * 0.10);
}
