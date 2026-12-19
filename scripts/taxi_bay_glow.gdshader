shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

uniform bool wet = false;
uniform bool night = false;
uniform int status = 0;

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float edge = 1.0 - smoothstep(0.17, 1.0, length(p));
	float ripple = 0.78 + 0.22 * cos(p.y * 48.0 - TIME * 5.0);
	ALBEDO = vec3(0.20, 0.58, 0.76);
	if (status == 1) {
		ALBEDO = vec3(0.95, 0.54, 0.16);
	} else if (status == 2) {
		ALBEDO = vec3(0.26, 0.86, 0.50);
	}
	vec2 rim = abs(p);
	float outline = (1.0 - smoothstep(0.018, 0.051, abs(rim.x - 0.82)))
		* (1.0 - smoothstep(0.78, 0.91, rim.y));
	float daylight_edges = outline * 0.19;
	ALPHA = night ? edge * edge * (wet ? 0.19 * ripple : 0.095) + daylight_edges * 0.45 : daylight_edges;
}
