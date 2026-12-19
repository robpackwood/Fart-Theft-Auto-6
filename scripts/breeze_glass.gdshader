shader_type spatial;
render_mode depth_draw_never;

uniform bool wet = false;
varying vec3 glass_position;

void vertex() {
	glass_position = VERTEX;
}

void fragment() {
	float grazing = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(grazing, 2.3);
	float base = 1.0 - smoothstep(0.009, 0.025, glass_position.y);
	// Cylinders are centered on their origin, so only the lower edge gets the molded lip.
	base *= smoothstep(0.096, 0.15, -glass_position.y);
	vec2 cells = UV * vec2(26.0, 12.0);
	vec2 tile = floor(cells);
	float seed = fract(sin(dot(tile, vec2(17.9, 43.7))) * 4375.15);
	vec2 drop = (fract(cells) - vec2(0.24 + seed * 0.5, 0.48)) * vec2(1.0, 0.67);
	float bead = (wet ? 1.0 : 0.0) * step(0.43, seed) * (1.0 - smoothstep(0.075, 0.18, length(drop)));
	float glint = bead * (1.0 - smoothstep(0.018, 0.082, length(drop + vec2(0.03, 0.055))));
	ALBEDO = mix(vec3(0.33, 0.58, 0.50), vec3(0.75, 0.93, 0.85), rim);
	ALBEDO += glint * vec3(0.21, 0.26, 0.28);
	ROUGHNESS = 0.19 - bead * 0.08;
	SPECULAR = 0.63;
	ALPHA = 0.26 + rim * 0.47 + base * 0.20 + bead * 0.06;
}
