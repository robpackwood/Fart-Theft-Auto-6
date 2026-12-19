shader_type spatial;
varying vec3 paper_face;
varying float front;

void vertex() {
	paper_face = VERTEX;
	front = NORMAL.z;
}

float fiber(vec2 cell) {
	return fract(sin(dot(cell, vec2(31.17, 117.91))) * 43758.5453);
}

void fragment() {
	float grain = fiber(floor(UV * vec2(120.0, 80.0)));
	float fibers = fiber(floor(UV * vec2(84.0, 210.0)));
	float edge = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float crease = 1.0 - smoothstep(0.006, 0.025, abs(UV.y - 0.55));
	ALBEDO = vec3(0.72, 0.61, 0.43) * (0.86 + 0.12 * grain + 0.08 * fibers);
	ALBEDO *= 0.81 + 0.19 * smoothstep(0.0, 0.07, edge) - 0.06 * crease;
	if (front > 0.5) {
		vec2 page = paper_face.xy + 0.5;
		float rule = 1.0 - smoothstep(0.003, 0.008, abs(page.y - 0.71));
		float top_margin = smoothstep(0.05, 0.065, page.x) * (1.0 - smoothstep(0.935, 0.95, page.x));
		float columns = smoothstep(0.06, 0.09, page.x) * (1.0 - smoothstep(0.90, 0.93, page.x));
		columns *= smoothstep(0.075, 0.14, abs(fract(page.x * 3.0) - 0.5) * -1.0 + 0.5);
		float line = 1.0 - smoothstep(0.08, 0.22, abs(fract(page.y * 38.0) - 0.5));
		float type = columns * line * smoothstep(0.025, 0.043, page.y) * (1.0 - smoothstep(0.17, 0.195, page.y));
		ALBEDO = mix(ALBEDO, vec3(0.13, 0.081, 0.061), max(rule * top_margin * 0.72, type * 0.67));
	}
	ROUGHNESS = 0.94;
}
