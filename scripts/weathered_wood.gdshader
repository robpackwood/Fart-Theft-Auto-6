shader_type spatial;
uniform sampler2D walnut:repeat_enable,filter_linear_mipmap_anisotropic;
#include "res://scripts/palette.gdshaderinc"
uniform bool slat_colors = false;
varying flat vec3 timber;
uniform vec4 stain : source_color;
uniform bool wet = false;
uniform bool deck_planks = false;
varying vec3 board;
varying vec3 axis;
varying vec3 world_at;

void vertex() {
	timber = slat_colors ? art_color(COLOR.rgb) : stain.rgb;
	board = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)) * VERTEX;
	axis = NORMAL;
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

#include "res://scripts/cartoon_light.gdshaderinc"
void fragment() {
	float side = abs(axis.x);
	vec2 grain_uv = vec2(board.x + board.z * side, board.y + board.z * abs(axis.y));
	bool deck_top = deck_planks && axis.y > 0.5;
	if (deck_top) {
		grain_uv = board.zx;
	}
	float footprint = max(length(dFdx(grain_uv)), length(dFdy(grain_uv)));
	float fine_detail = 1.0 - smoothstep(0.004, 0.018, footprint);
	float ring_detail = 1.0 - smoothstep(0.018, 0.062, footprint);
	float waviness = sin(grain_uv.x * 5.6 + sin(grain_uv.x * 12.1 + grain_uv.y * 8.0) * 0.36) * 0.011;
	vec2 knot_uv = vec2((grain_uv.x - 0.17) * 9.5, grain_uv.y * 36.0);
	float knot = exp(-dot(knot_uv, knot_uv));
	float pores = sin((grain_uv.y + waviness) * 295.0 + knot * 4.0);
	float rings = sin((grain_uv.y + waviness) * 71.0 + knot * 2.3);
	float edge = smoothstep(0.39, 0.49, max(abs(UV.x - 0.5), abs(UV.y - 0.5)));
	float patches = sin(world_at.x * 14.0 + sin(world_at.z * 11.3)) * cos(world_at.z * 21.0 - world_at.y * 11.0);
	float moss = smoothstep(0.52, 0.93, patches) * edge * 0.40;
	float moisture = wet ? (0.47 + 0.39 * max(axis.y, 0.0)) : 0.0;
	vec3 wood = timber * (0.85 + pores * fine_detail * 0.052 + rings * ring_detail * 0.055 - knot * 0.26 + edge * 0.12);
	vec3 oak=texture(walnut,grain_uv*vec2(.52,1.18)+world_at.xz*.029).rgb;
	wood*=1.+(.727*(oak.r-.5)-.19*oak.g-.31*oak.b)*ring_detail;
	if (deck_top) {
		float row = (board.x + 6.6) / 0.245;
		float course = (board.z + 7.2 + mod(floor(row), 3.0) * 0.83) / 2.49;
		float board_seed = fract(sin(dot(floor(vec2(row, course)), vec2(19.3, 87.7))) * 43758.5453);
		float length_end = min(fract(course), 1.0 - fract(course)) * 2.49;
		float width_edge = min(fract(row), 1.0 - fract(row)) * 0.245;
		float seam_at = min(length_end, width_edge);
		float seam = 1.0 - smoothstep(0.003, 0.014 + min(0.012, footprint), seam_at);
		float lip = (1.0 - smoothstep(0.004, 0.016, abs(seam_at - 0.017))) * ring_detail;
		vec2 fastener_at = vec2(abs(length_end - 0.071), abs(width_edge - 0.048));
		float screw = (1.0 - smoothstep(0.006, 0.012 + footprint * 0.27, length(fastener_at))) * ring_detail;
		wood *= 0.86 + board_seed * 0.27 - seam * 0.47 + lip * 0.17;
		wood = mix(wood, vec3(0.15, 0.16, 0.15), screw * 0.78);
		moss = max(moss, edge * smoothstep(0.52, 0.84, board_seed) * 0.22);
	}
	ALBEDO = mix(wood, vec3(0.093, 0.13, 0.061), moss) * (1.0 - moisture * 0.24);
	ROUGHNESS = mix(0.81 + edge * 0.14, 0.39 + moss * 0.21, moisture)+.08*oak.b-.06*oak.r;
}
