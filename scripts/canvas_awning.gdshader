shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D suncloth : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D canvas_fibres:repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec4 dye : source_color;
uniform bool wet = false;
OBJECT_VALUE bool windsock = false;
OBJECT_VALUE bool cargo_canvas = false;
OBJECT_VALUE float sleeve_center = 0.0;
OBJECT_VALUE vec2 sock_motion = vec2(0.0);
varying vec3 world_pos;
varying vec3 local_pos;
varying vec3 local_normal;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_pos = VERTEX;
	local_normal = NORMAL;
	if (windsock) {
		float along = (sleeve_center + VERTEX.y) / 1.30;
		float tip_weight = along * along;
		float tension = sock_motion.x;
		float flutter = sin(sock_motion.y - along * 5.5) + sin(sock_motion.y * 1.75 - along * 11.0) * 0.24;
		VERTEX.x += flutter * tip_weight * tension * (wet ? 0.077 : 0.103);
		VERTEX.z += tip_weight * (0.16 - tension * 0.12 + (wet ? 0.037 : 0.0));
	}
}
void fragment() {
	vec2 p = vec2(world_pos.x, world_pos.z + world_pos.y);
	if (windsock) {
		p = vec2(atan(local_pos.z, local_pos.x) / TAU, local_pos.y);
	} else if (cargo_canvas) {
		p = vec2(local_pos.x + local_pos.y, local_pos.z + local_pos.y);
	}
	float footprint = max(length(dFdx(p)), length(dFdy(p)));
	float close_detail = 1.0 - smoothstep(0.006, 0.028, footprint);
	float warp = sin(p.x * 220.0 + 0.24 * sin(p.y * 12.0));
	float weft = sin(p.y * 192.0);
	float weave = (warp * weft * 0.041 + (warp + weft) * 0.012) * close_detail;
	float fold = sin(p.y * 17.0 + sin(p.x * 3.1)) * 0.026;
	float soak = smoothstep(-0.48, 0.63, sin(p.x * 4.2 + sin(p.y * 2.5)) + 0.28 * sin(p.x * 17.0 - p.y * 3.4));
	float moisture = wet ? 0.35 + 0.65 * soak : 0.0;
	float edge = 0.5 - abs(local_pos.y);
	float hem = (1.0 - smoothstep(0.065, 0.15, edge)) * smoothstep(0.5, 0.9, abs(local_normal.z));
	float stitch = (1.0 - smoothstep(0.015, 0.04, abs(edge - 0.11)));
	stitch *= (1.0 - smoothstep(0.19, 0.35, abs(fract(world_pos.x * 98.0) - 0.5))) * hem * close_detail;
	if (windsock) {
		float distance_to_seam = 0.13 - abs(local_pos.y);
		hem = 1.0 - smoothstep(0.007, 0.018, distance_to_seam);
		float thread = 1.0 - smoothstep(0.19, 0.38, abs(fract(p.x * 72.0) - 0.5));
		stitch = (1.0 - smoothstep(0.002, 0.005, abs(distance_to_seam - 0.008))) * thread * close_detail;
	} else if (cargo_canvas) {
		float seam_distance = abs(local_pos.y - 0.088);
		float piping = 1.0 - smoothstep(0.004, 0.012, seam_distance);
		float thread = 1.0 - smoothstep(0.14, 0.34, abs(fract((local_pos.z + local_pos.x) * 68.0) - 0.5));
		hem = piping * 2.2;
		stitch = (1.0 - smoothstep(0.002, 0.005, abs(seam_distance - 0.011))) * thread * close_detail;
		fold += sin(p.y * 51.0 + p.x * 9.0) * 0.048;
	}
	vec3 canvas=texture(canvas_fibres,p*2.67).rgb;
	weave+=close_detail*(.34*(canvas.r-.5)+.17*(canvas.g-.54)+.07*(canvas.b-.5));
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 flax=texture(suncloth,p*1.476).rgb-.5;
	weave+=close_detail*(.23*flax.g+.136*flax.b)+.24*flax.r;
	moisture*=1.+.34*flax.b;
#endif
	ALBEDO = dye.rgb * (0.91 + weave + fold - hem * 0.10 + stitch * 0.23) * (1.0 - moisture * 0.26);
	ROUGHNESS = mix(0.94, 0.64, moisture);
}
