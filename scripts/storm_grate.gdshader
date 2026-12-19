shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"

uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool wet = false;
varying vec2 world_position;

void vertex() {
	VERTEX.y -= 0.018;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = UV;
	float grain = aggregate_relief(grit,world_position*0.72);
	float scale = max(length(dFdx(p)),length(dFdy(p)));
	float near_detail = 1.0-smoothstep(0.018,0.16,scale);
	float noise = 0.58*mineral_field(world_position*11.5)+grain+0.14;
	float inset = smoothstep(0.07, 0.12, min(p.x, 1.0 - p.x));
	inset *= smoothstep(0.08, 0.13, min(p.y, 1.0 - p.y));
	float bar_at = fract(p.y*7.0)-0.5;
	float bar = abs(bar_at);
	float slot = (1.0 - smoothstep(0.16, 0.22, bar)) * inset;
	float brace = 1.0-smoothstep(0.019,0.035,abs(p.x-0.5));
	slot *= 1.0-brace;
	float bevel = (1.0 - smoothstep(0.04, 0.085, abs(bar - 0.24))) * inset;
	vec2 fastener = abs(p - 0.5);
	float bolt = 1.0 - smoothstep(0.031, 0.045, length((fastener - vec2(0.413, 0.416)) * vec2(1.0, 1.3)));
	float screw = bolt * (1.0 - smoothstep(0.006, 0.011, abs(fastener.x - 0.413 + (fastener.y - 0.416) * 0.5)));
	float edge = min(min(p.x, 1.0 - p.x), min(p.y, 1.0 - p.y));
	float frame = 1.0 - smoothstep(0.009, 0.023, abs(edge - 0.048));
	float reveal = 1.0 - smoothstep(0.005, 0.017, abs(edge - 0.026));
	float inner_lip = (1.0 - smoothstep(0.005, 0.018, abs(edge - 0.093))) * (1.0 - inset);
	float rust = smoothstep(0.30, 0.66, noise) * (1.0 - inset * 0.54);
	vec2 cell = floor(world_position / 23.0);
	float age = fract(sin(dot(cell, vec2(27.63, 91.17))) * 43758.5453);
	rust = clamp(rust * (0.65 + age * 0.60), 0.0, 1.0);
	vec3 iron = mix(vec3(0.19, 0.205, 0.217), vec3(0.37, 0.19, 0.093), rust * 0.66);
	float runoff = wet ? pow(max(0.0, sin(abs(p.y - 0.5) * 58.0 + TIME * 5.0 + p.x * 9.0)), 8.0) * inset : 0.0;
	float trickle = runoff * slot * smoothstep(0.35, 0.67, noise + p.x * 0.25);
	vec3 surface = iron * (1.0 - reveal * 0.48) + bevel * 0.065 + bolt * 0.12 - screw * 0.13 + frame * 0.053 + inner_lip * 0.032;
	float damp = (1.0-inset)*(1.0-near_detail*0.25);
	surface *= 0.96+0.84*grain-0.14*damp;
	vec2 slope = vec2(0.02,sign(bar_at)*bevel*0.23*(1.0-brace));
	ALBEDO = art_color(mix(surface*(wet ? 0.76 : 1.0),vec3(0.019,0.024,0.028),slot));
	NORMAL_MAP = vec3(vec2(0.5)+(slope+0.12*grain)*near_detail,1.0);
	AO = clamp(1.0-0.75*slot-0.21*reveal,0.18,1.0);
	ALBEDO += vec3(0.042, 0.058, 0.067) * runoff * (1.0 - slot);
	ALBEDO += vec3(0.025, 0.045, 0.053) * trickle;
	METALLIC = (0.52 - rust * 0.39) * (1.0 - slot);
	ROUGHNESS = wet ? 0.35 + rust * 0.35 - runoff * 0.13 - trickle * 0.04 : 0.62 + rust * 0.26;
}
