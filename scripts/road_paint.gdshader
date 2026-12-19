shader_type spatial;
#include "res://scripts/street_shadows.gdshaderinc"
#include "res://scripts/vehicle_road_light.gdshaderinc"
#include "res://scripts/road_repairs.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"
#include "res://scripts/ground_weather.gdshaderinc"
uniform sampler2D substrate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D substrate_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color;
uniform float wetness = 0.0;
varying vec2 street;
varying vec2 stencil;
void vertex() {
	// Keep the stencil close to the road, even at a low camera angle.
	VERTEX.y *= 0.11;
	street = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	stencil = VERTEX.xz;
}
float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float surface_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	float bottom = mix(grain(cell), grain(cell + vec2(1.0, 0.0)), blend.x);
	float top = mix(grain(cell + vec2(0.0, 1.0)), grain(cell + vec2(1.0)), blend.x);
	return mix(bottom, top, blend.y);
}
void fragment() {
	float footprint = max(length(dFdx(street)), length(dFdy(street)));
	// An oblique dash can cover only a fraction of a pixel along the
	// road while still being several pixels wide across it.
	vec2 pixel = max(fwidth(stencil), vec2(1.0));
	float ink_area = 1.0 / (pixel.x * pixel.y);
	float grit = mix(surface_noise(street * 54.0), 0.5, smoothstep(0.007, 0.025, footprint));
	vec2 drift = ground_drift(street);
	float age = smoothstep(0.14,0.83,mineral_field(street*0.065)+0.41*drift.x);
	float wear = mineral_field(street*vec2(1.6,2.84))-age*0.44;
	float coverage = smoothstep(-0.12, 0.36, wear + grit * 0.46);
	float edge = 0.5 - max(abs(stencil.x), abs(stencil.y));
	float chips = mix(smoothstep(0.55, 0.82, surface_noise(street * 36.0)), 0.24, smoothstep(0.012, 0.046, footprint));
	float worn_edge = (1.0 - smoothstep(0.005, 0.055, edge)) * chips;
	// Follow the same wheel paths as the braking marks in the asphalt.
	vec2 lane = abs(mod(street + 11.5, 23.0) - 11.5);
	float across = min(lane.x, lane.y);
	float inner_wheel = 1.0 - smoothstep(0.06, 0.33, abs(across - 1.32));
	float outer_wheel = 1.0 - smoothstep(0.06, 0.29, abs(across - 2.95));
	float tire_scuff = max(inner_wheel, outer_wheel) * (0.24 + 0.35 * chips);
	float bare = max(max(worn_edge * 0.88, (1.0 - coverage) * 0.38), tire_scuff);
	vec2 junction = floor((street + 11.5) / 23.0);
	float seed = grain(junction + vec2(23.0, 46.0));
	float patches = 2.0*mineral_field(street*0.72)-1.0;
	vec2 trench = utility_trench(street - junction * 23.0, seed, patches);
	if (trench.x > 0.55) {
		discard;
	}
	bare = max(bare, trench.y * (0.58 + chips * 0.36));
	vec2 uv = (street+drift)/5.9;
	float texture_grit=aggregate_relief(substrate,uv);
	float flakes = smoothstep(0.44,0.8,chips+texture_grit*1.5);
	bare = clamp((bare+flakes*0.41)*(0.46+age*0.61),0.0,1.0);
	vec3 ink = tint.rgb*(0.99+0.089*grit+texture_grit*0.66-0.08*age);
	vec3 exposed = vec3(0.095, 0.100, 0.109) * (0.70 + grit * 0.44);
	vec3 paint = mix(ink, exposed, bare * 0.63);
	ALBEDO = mix(vec3(0.255, 0.265, 0.302), paint, ink_area) * (1.0 - wetness * 0.10) * street_shadow(street);
	NORMAL_MAP = texture(substrate_normal,uv).rgb;
	NORMAL_MAP_DEPTH = 0.38+bare*0.43;
	ROUGHNESS = mix(mix(0.90, 0.62, wetness), 0.86, bare);
	SPECULAR = mix(0.28, 0.52, wetness);
	float breakup = mix(0.58, 0.34, bare) * (0.83 + grit * 0.17);
	EMISSION = rear_road_light(street, wetness, breakup) + front_road_light(street, wetness, breakup);
}

void light() {
	float incidence = max(dot(NORMAL, LIGHT), 0.0);
	float retro = pow(max(dot(normalize(VIEW), LIGHT), 0.0), 14.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 reflected = ALBEDO * (incidence * 0.32 + retro * sqrt(incidence) * 0.37);
#else
	vec3 reflected = vec3(incidence * 0.32 + retro * sqrt(incidence) * 0.37);
#endif
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * reflected;
}
