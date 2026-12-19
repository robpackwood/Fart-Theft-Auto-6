shader_type spatial;

uniform vec4 ink : source_color;
uniform bool night = false;
uniform bool wet = false;
varying vec2 paper_position;

void vertex() {
	paper_position = VERTEX.xy * vec2(2.28, 0.72);
}

void fragment() {
	vec2 p = paper_position;
	vec2 dot_cell = floor(p * 185.0);
	float grain = fract(sin(dot(dot_cell, vec2(27.13, 113.7))) * 43758.5453);
	float edge = max(abs(p.x) / 1.14, abs(p.y) / 0.36);
	float wear = smoothstep(0.85, 1.0, edge) * grain;
	float paper_join = 1.0 - smoothstep(0.001, 0.008, abs(abs(p.x) - 0.39 + p.y * 0.012));
	float runoff = smoothstep(0.52, 0.92, sin(p.x * 37.0 + sin(p.x * 16.0)))
		* smoothstep(-0.36, 0.25, p.y + sin(p.x * 12.0) * 0.18);
	float moisture = float(wet) * (0.32 + runoff * 0.68);
	vec3 print_color = mix(ink.rgb * (0.92 + grain * 0.15), vec3(0.43, 0.36, 0.25), wear * 0.60);
	ALBEDO = print_color * (1.0 - paper_join * 0.18 - moisture * 0.23);
	ROUGHNESS = mix(0.79, 0.42, moisture);
	float horizontal = min(abs(p.x - 0.72), abs(p.x + 0.72));
	float beam = 1.0 - smoothstep(0.0, 0.77, length(vec2(horizontal, (0.40 - p.y) * 0.72)));
	EMISSION = night ? ALBEDO * (0.42 + 1.35 * beam) * vec3(1.0, 0.86, 0.68) : vec3(0.0);
}
