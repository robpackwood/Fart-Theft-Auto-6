shader_type spatial;

uniform vec4 cardboard : source_color;
uniform bool damaged = false;
varying vec3 panel;

void vertex() {
	panel = VERTEX;
}

void fragment() {
	float fiber = fract(sin(dot(floor(panel * vec3(90.0, 22.0, 85.0)), vec3(12.7, 39.4, 72.1))) * 43758.5453);
	float crease = 1.0 - smoothstep(0.015, 0.045, abs(panel.x + panel.y * 0.57 - 0.19));
	float fold = damaged ? crease * smoothstep(-0.35, 0.38, panel.z) : 0.0;
	ALBEDO = cardboard.rgb * (0.88 + fiber * 0.18 - fold * 0.44);
	ROUGHNESS = 0.83 + fold * 0.13;
}
