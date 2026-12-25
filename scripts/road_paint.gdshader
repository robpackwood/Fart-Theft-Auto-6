shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/street_shadows.gdshaderinc"
#include "res://scripts/road_repairs.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"
#include "res://scripts/ground_weather.gdshaderinc"
#include "res://scripts/road_grit.gdshaderinc"
#include "res://scripts/pavement_finish.gdshaderinc"
#include "res://scripts/traffic_wear.gdshaderinc"
uniform sampler2D substrate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D substrate_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D line_beads:repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D catseye : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 line_tint : source_color;
// Fragment to light, using the actual direction of each headlight.
varying float beads;
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/rain_puddles.gdshaderinc"
varying vec2 street;
varying vec2 stencil;
varying vec2 edge_distance;
void vertex() {
	// Keep the stencil close to the road, even at a low camera angle.
	VERTEX.y *= 0.11;
	// Set downtown stencil planes four millimetres above the road. Parking
	// and plaza markings sit on their own raised surfaces.
	if (MODEL_MATRIX[3].y>=.001 && MODEL_MATRIX[3].y<.017)
		VERTEX.y -= MODEL_MATRIX[3].y+.006;
	edge_distance=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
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
	float coverage_tone = 0.99+0.089*grit+texture_grit*0.66-0.08*age;
	vec3 ink = line_tint.rgb*coverage_tone;
	vec3 exposed = vec3(0.095, 0.100, 0.109) * (0.70 + grit * 0.44);
	vec2 road_dx=dFdx(street),road_dy=dFdy(street);
	vec3 bed=pavement_grain(street,road_dx,road_dy);
	vec3 stress=pavement_stress(street,road_dx,road_dy);
	vec4 stones=road_stone(street,road_dx,road_dy);
	vec3 faults=surface_breaks(street,footprint);
	ink*=1.+.39*stones.z;
	float worn=clamp(dot(faults,vec3(.98,.78,.86))+.35*bed.g+.91*stress.r+.19*stress.g,.0,1.);
	// The extruder follows the long axis of the street. Sample derivatives
	// before turning the coordinate system at the middle of a junction.
	bool north=lane.x<lane.y;
	vec2 flow=north?street:street.yx;
	vec3 film=textureGrad(catseye,flow/.72,(north?road_dx:road_dx.yx)/.72,(north?road_dy:road_dy.yx)/.72).rgb;
	float close=1.-smoothstep(.017,.063,footprint);
	float binder=(film.g-.501)*close;
	float peel=film.b*close*(.264+.479*age+.612*max(inner_wheel,outer_wheel)+.73*worn_edge);
	ink*=1.+.212*binder;
	worn=clamp(worn+.82*peel,.0,1.);
	ink*=.957+.14*bed.r+.09*(stress.b-.5);
	float loss = bare * 0.63;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Tint is already linear. Match the worn paint's display-space
	// attenuation before bright sun and the highlight rolloff.
	ink *= coverage_tone * 0.82;
	loss *= 2.0-loss;
	vec4 grit_detail=aggregate_grit(street,road_dx,road_dy);
	vec3 stripe=textureGrad(line_beads,flow*2.14,(north?road_dx:road_dx.yx)*2.14,
		(north?road_dy:road_dy.yx)*2.14).rgb;
	float bead_mask=(stripe.r-.132)*close;
	binder+=.49*(stripe.b-.5)*close;
	ink*=1.+.158*bead_mask+.081*(stripe.b-.5)*close;
	film.r+=bead_mask*.46;
	peel+=stripe.g*close*(.31+.38*age+.61*worn_edge);
	worn=clamp(worn+stripe.g*close*(.39+.31*age+.42*worn_edge),.0,1.);
	// Worn thermoplastic pulls away at recesses, first on the tire paths.
	vec2 margin=(vec2(.5)-abs(stencil))*edge_distance;
	float mm=min(margin.x,margin.y);
	float ridge=1.-smoothstep(.0019,.0084,mm);
	float raggedness=clamp(.25+grit_detail.w+.51*chips+.36*grit_detail.z,.0,1.);
	float pits=grit_detail.w*(.52+.41*age+.31*max(inner_wheel,outer_wheel));
	pits+=ridge*raggedness*.78*close;
	pits+=smoothstep(.18,.48,grit_detail.z)*(.18+.59*age+.26*tire_scuff);
	if (mm < .0036*raggedness*close) discard;
	loss=mix(loss,1.,clamp(pits+.31*worn_edge,.0,.96));
	ink*=1.+grit_detail.z*.79-.14*age;
	exposed*=1.+grit_detail.z*.61;
#endif
	loss=mix(loss,1.,worn);
	exposed=mix(exposed,vec3(.231,.244,.271),.72)*max(.19,1.-.64*stress.r-dot(faults,vec3(.55,.38,.49))+.55*stones.z);
	// A broken edge reveals the real aggregate, preserving every repair.
	float raw=close*(.153*chips+.172*film.b+.093*abs(binder));
	if(faults.x>.71 || faults.z>.84 || edge<.041*raw || (peel>.83 && loss>.81))discard;
	beads=(.88+1.53*film.r+.282*binder)*max(.0,1.-loss)*(1.-.61*wetness)*ink_area;
	vec3 paint = mix(ink, art_color(exposed), loss);
	ALBEDO = mix(art_color(vec3(0.255, 0.265, 0.302)), paint, ink_area) * (1.0 - wetness * 0.10) * street_shadow(street);
	NORMAL_MAP = texture(substrate_normal,uv).rgb;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	NORMAL_MAP.xy+=grit_detail.xy*(.54+.37*loss);
#endif
	vec2 slope=planar_slope(road_dx,road_dy,broken_height(faults)+bed.b*.00076-bed.g*.00082-stress.r*.0038-stress.g*.00171+.0017*(1.-loss)+.00107*binder);
	NORMAL_MAP.xy+=stones.xy*(.32+.46*loss)+vec2(-slope.x,slope.y)*.41;
	NORMAL_MAP_DEPTH = 0.34+bare*0.39;
	ROUGHNESS = mix(mix(0.90, 0.62, wetness), 0.86, bare);
	SPECULAR = mix(0.28, 0.52, wetness);
	// The thermoplastic sits just above the aggregate. Keep worn sections
	// in the same world-space puddles as the road between the stripes.
	if(wetness>.0){
		float wheel=max(inner_wheel,outer_wheel)*smoothstep(3.44,5.13,max(lane.x,lane.y));
		float crown=standing_water(street,drift,wheel,smoothstep(3.76,4.46,across),grit-.5,footprint);
		float pool=crown*(.74+.22*loss)*smoothstep(.09,.74,wetness);
		vec3 waves=water_rings(street,footprint,pool);
		vec3 at_m=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		vec3 incident=normalize(at_m-CAMERA_POSITION_WORLD);
		EMISSION=film_light(at_m,incident,NORMAL_MAP.xy-.5,waves,pool);
		NORMAL_MAP.xy=mix(NORMAL_MAP.xy,.5+.046*waves.xy,pool);
		ROUGHNESS=mix(ROUGHNESS,.16,pool);
		ALBEDO*=1.-.14*wetness-.38*pool;
	}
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
	// A narrow response when source and eye are close, with a dimmer
	// shoulder visible from the chase camera. Damp beads return less light.
	if(!LIGHT_IS_DIRECTIONAL){
		float return_angle=max(.0,dot(normalize(VIEW),LIGHT));
		float beam=.22*pow(return_angle,69.)+.49*retro*sqrt(incidence);
		SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*beam*beads*(.23+.77*line_tint.rgb);
	}
}
