shader_type spatial;
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"
#include "res://scripts/glass_finish.gdshaderinc"
#include "res://scripts/window_sets.gdshaderinc"
uniform bool night = false;
uniform bool wet = false;
#ifdef FRONT_FADE
uniform float street_cover=1.;
#else
uniform vec2 preview_window = vec2(-10000.);
#endif
uniform vec2 live_window = vec2(-10000.);
uniform float stock_layout = 0.0;
#include "res://scripts/street_display.gdshaderinc"
uniform bool open_at_night = false;
varying vec3 pane_origin;
varying flat vec2 opening_size;
varying vec2 pane_uv;
varying vec3 street_at;
#include "res://scripts/coastal_reflection.gdshaderinc"

void vertex() {
	pane_origin = MODEL_MATRIX[3].xyz;
	opening_size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	// Retire just the two stand-in panes for the currently furnished shop.
#ifndef FRONT_FADE
	vec2 gap = abs(pane_origin.xz-live_window);
	if(abs(gap.x-2.6)<.03 && gap.y<.03) VERTEX=vec3(0.);
	gap=abs(pane_origin.xz-preview_window);
	if(abs(gap.x-2.6)<.03 && gap.y<.03) VERTEX=vec3(0.);
#endif
	street_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pane_uv = vec2(VERTEX.x, -VERTEX.y) + 0.5;
}

void fragment() {
	vec3 tangent_view = vec3(dot(VIEW, TANGENT), dot(VIEW, BINORMAL), dot(VIEW, NORMAL));
	vec2 shift = clamp(tangent_view.xy / max(abs(tangent_view.z), 0.45), vec2(-1.0), vec2(1.0));
	vec2 glass_uv = pane_uv;
	float variant = fract(sin(dot(floor(pane_origin.xz), vec2(32.7, 17.9))) * 43758.5453);
	// Reconstruct the physical opening, including narrower side bays.
	vec2 meter=opening_size;
	vec3 film=glass_condition(glass_uv*meter+pane_origin.xz,min(glass_uv,1.-glass_uv)*meter,wet?1.:.0,distance(street_at,CAMERA_POSITION_WORLD));
	float stock=stock_layout;
	// All Cycles stages use a 4 x 3 m orthographic camera.
	// Shorter panes reveal less of the same scene at a lower eye line.
	float center=mix(.435,.464,smoothstep(1.075,1.69,meter.y));
	vec2 start=vec2(.5,center)+(glass_uv-.5)*meter*vec2(.25,-.333333);
	// Both the binormal and the image plane point up.
	float pixel=max(fwidth(glass_uv.x),fwidth(glass_uv.y))*.637;
	vec3 room=street_display(stock,variant,start,shift,pixel,TIME);
	float reflection = pow(max(0.0, 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)))), 2.0);
	float skyline = smoothstep(0.41, 0.46, glass_uv.y + shift.y * 0.15);
	vec3 glass = mix(vec3(0.12, 0.18, 0.23), vec3(0.38, 0.46, 0.53), (1.0 - glass_uv.y) * (1.0 - skyline * 0.34));
	vec3 pane_normal=normalize(NORMAL+film.x*(TANGENT-.71*BINORMAL));
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-normalize(VIEW),pane_normal);
	NORMAL=pane_normal;
	if (!gas_rt) {
		glass = mix(glass, coastal_glass(street_at, ray, false, night, wet), 0.72);
	}
	float streak = sin(glass_uv.x * 146.0 + variant * 12.0) * sin(glass_uv.y * 8.5 - TIME * 1.6);
	float runoff = wet ? smoothstep(0.84, 0.99, streak) : 0.0;
	float sill_water = 0.0;
	if (wet) {
		float columns = glass_uv.x * 31.0;
		float seed = fract(sin(floor(columns) * 38.5 + variant * 17.0) * 43758.5453);
		float bottom = 1.0 - glass_uv.y;
		float bead = 1.0 - smoothstep(0.11, 0.25, length(vec2(fract(columns) - 0.5, (bottom - 0.036) * 11.0)));
		float meniscus = (1.0 - smoothstep(0.006, 0.026, abs(bottom - 0.014))) * (0.32 + seed * 0.5);
		float detail = 1.0 - smoothstep(0.14, 0.55, fwidth(columns));
		sill_water = max(bead * seed, meniscus) * detail;
	}
	glass += runoff * vec3(0.06, 0.09, 0.11) + sill_water * vec3(0.10, 0.15, 0.17);
	float mix_glass = min(0.92, (night ? 0.12 : 0.25) + reflection * 0.62 + sill_water * 0.23);
	float edge = min(min(glass_uv.x, 1.0 - glass_uv.x) * 1.61, min(glass_uv.y, 1.0 - glass_uv.y));
	float inset = 0.54 + 0.46 * smoothstep(0.0, 0.101, edge);
	float smudge = mineral_field(glass_uv*vec2(43.0,7.0)+pane_origin.xz);
	float grain_fade = 1.0-smoothstep(0.002,0.012,max(fwidth(glass_uv.x),fwidth(glass_uv.y)));
	float grime = mix(0.5,mineral_field(glass_uv*vec2(151.0,89.0)+pane_origin.zx),grain_fade);
	float patina = smoothstep(0.42,0.92,smudge*0.54+grime*0.49) * (1.0-smoothstep(0.031,0.34,edge));
	room *= (1.0 - 0.17 * patina) * (0.96 + 0.09 * grime);
	room = art_color(room);
	glass = art_color(glass);
	if (gas_rt) {
		glass = mix(glass, trace_city(street_at + ray*0.1, normalize(ray), 0.084), 0.85);
	}
	// Some shops have a pair of etched safety stripes across the glass.
	float stripe = abs(abs(glass_uv.y-0.64)-0.022);
	float aa = max(0.001,fwidth(glass_uv.y));
	float etching = (1.0-smoothstep(0.006-aa,0.006+aa,stripe))*step(0.66,variant);
	etching *= 1.0-smoothstep(0.009,0.037,aa);
	vec3 diffuser = art_color(vec3(0.74,0.78,0.73));
	glass *= mix(vec3(0.85,1.04,1.08),vec3(1.08,0.96,0.89),variant);
	glass = mix(glass,diffuser,etching*0.63+patina*0.29);
	room = pane_finish(mix(room,diffuser,etching*0.36),film,glass);
	ALBEDO = mix(room, glass, mix_glass) * 0.32 * inset;
	EMISSION = mix(room * (night ? (open_at_night ? 0.98 : 0.42) : 0.89), glass * 0.79, mix_glass) * inset;
	ROUGHNESS = 0.159 + film.y*.29 + etching*0.37 + patina*0.25 - max(runoff, sill_water) * 0.08;
#ifdef FRONT_FADE
	ALPHA=street_cover;
#endif
	if(gas_city_power.x>.5){
		float current=city_supply(street_at);
		ALBEDO*=mix(.38,1.,current);
		EMISSION*=mix(.034,1.62,current);
	}
}
