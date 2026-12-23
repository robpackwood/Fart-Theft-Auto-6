shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
#include "res://scripts/power_grid.gdshaderinc"
uniform float wetness = 0.0;
varying vec2 ground_position;

void vertex() {
	ground_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float falloff = 1.0 - smoothstep(0.10, 0.98, r);
	ALBEDO = vec3(1.0, 0.58, 0.19);
	vec2 world = ground_position;
	float water = smoothstep(0.20, 0.84, sin(world.x * 0.81 + sin(world.y * 0.58)) * cos(world.y * 0.79));
	float curb = smoothstep(0.08, 0.65, p.y);
	float reflected = wetness * water * curb * (0.88 + 0.12 * cos(world.y * 29.0 - TIME * 6.5));
	ALPHA = falloff * falloff * 0.31 + reflected * falloff * 0.38;
	if(gas_city_power.x>.5)ALPHA*=lamp_supply(world)*1.98;
}
