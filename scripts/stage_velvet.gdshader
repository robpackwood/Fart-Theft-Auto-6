shader_type spatial;

uniform vec4 fabric : source_color;
varying vec3 surface_at;

void vertex() {
	surface_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float pile = sin(surface_at.x * 170.0) * sin((surface_at.y + surface_at.z) * 131.0);
	float folds = 0.86 + 0.14 * cos(surface_at.x * 27.0);
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	ALBEDO = fabric.rgb * folds * (0.95 + 0.05 * pile + 0.23 * rim);
	ROUGHNESS = 0.88;
}
