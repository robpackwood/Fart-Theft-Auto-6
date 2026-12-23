shader_type spatial;
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/street_shadows.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"

#include "res://scripts/surface_grain.gdshaderinc"
#include "res://scripts/road_fines.gdshaderinc"
#include "res://scripts/road_grit.gdshaderinc"
#include "res://scripts/pavement_finish.gdshaderinc"
#include "res://scripts/surface_relief.gdshaderinc"
#include "res://scripts/ground_weather.gdshaderinc"
uniform sampler2D resurfaced : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D resurfaced_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D street_height : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D street_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D street_photo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D street_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

uniform bool paved_lot = false;
uniform bool night = false;
uniform bool live_reflections = false;
uniform vec2 storm_drain_offset;
#include "res://scripts/vehicle_road_light.gdshaderinc"
#include "res://scripts/road_repairs.gdshaderinc"
#include "res://scripts/traffic_wear.gdshaderinc"
#include "res://scripts/rain_puddles.gdshaderinc"
varying vec2 ground_position;
varying flat float flatness;

void vertex() {
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 face=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
	flatness=face.y;
	// Give exposed edges of a parking slab a vertical UV span.
	ground_position=world.xz+face.xz*world.y;
}

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float sealed_crack(vec2 p, float seed) {
	float bend = sin(p.y * 1.14 + seed) * 0.21 + sin(p.y * 3.7 + seed) * 0.058;
	float center = abs(p.x - bend);
	float seam = 1.0 - smoothstep(0.016, 0.043, center);
	return seam * (1.0 - smoothstep(0.65, 1.55, abs(p.y)));
}

void fragment() {
	vec2 p = ground_position;
	vec2 lane = abs(mod(p + 11.5, 23.0) - 11.5);
	float road = paved_lot ? 1.0 : 1.0 - step(4.55, min(lane.x, lane.y));
	float across = min(lane.x, lane.y);
	float along = max(lane.x, lane.y);
	vec2 avenue_uv = lane.x < lane.y ? p : p.yx;
	float pixel = length(fwidth(p));
	float close = 1.0 - smoothstep(0.034, 0.18, pixel);
	float pebbles = mix(0.5,grain(floor(p * 23.0)),close);
	float patches = 2.0*mineral_field(p * 0.72)-1.0;
	float shoulder = smoothstep(2.84, 4.5, across);
	vec3 scan;
	vec3 road_eye = CAMERA_POSITION_WORLD-vec3(p.x,0.0,p.y);
	vec2 drift = ground_drift(p);
	vec2 road_dx=dFdx(p),road_dy=dFdy(p);
	vec3 bed=pavement_grain(p,road_dx,road_dy);
	vec3 stress=pavement_stress(p,road_dx,road_dy);
	vec2 stone_uv = scan_surface(street_height,street_arm,(p+drift)/5.9,floor_slope(road_eye),
			vec3(0.955,0.913,0.452),vec3(3.9,3.75,2.67),0.0021,scan);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Differentiate the road plane, before the height lookup. Otherwise a
	// single pit can blur the photograph across many neighbouring stones.
	float base_grey=textureLod(street_photo,vec2(.5),10.).r;
	float sample_grey=textureGrad(street_photo,stone_uv,road_dx/5.9,road_dy/5.9).r;
	// Blend the scan with a second, rotated patch of the same bed.
	// Long mineral deposits decide where the aggregate changes. Use
	// continuous coordinates and derivatives across paving boundaries.
	float quarry = smoothstep(.23,.81,mineral_field(p*vec2(.271,.193)+drift));
	float blend = .73 * quarry * (1.-smoothstep(.019,.077,pixel));
	vec2 rotated = vec2(stone_uv.y,-stone_uv.x)*1.347+vec2(.394,.61);
	vec2 du = vec2(road_dx.y,-road_dx.x)*.2283;
	vec2 dv = vec2(road_dy.y,-road_dy.x)*.2283;
	if(blend>.001) {
		float rock_sample = textureGrad(street_photo,rotated,du,dv).r;
		sample_grey = mix(sample_grey,rock_sample,blend);
	}
	float grit=clamp(sqrt(sample_grey/max(.025,base_grey))-1.,-.36,.54);
#else
	float grit = aggregate_relief(street_photo, stone_uv);
#endif
	float rock = aggregate_relief(street_photo, cross_grain(p)/14.3-drift*0.11);
	float dust = mineral_field(p*vec2(2.65,2.73));
	float gravel = 1.0 + clamp(0.72*grit + 0.42*rock + 0.114*(dust-0.5),-0.241,0.265);
	vec3 asphalt = vec3(0.286,0.297,0.324) * gravel * (0.92 + 0.082*patches);
	// At speed the two wheel tracks are more legible than individual stones.
	float shine_mask = smoothstep(3.44,5.13,along)*(paved_lot ? 0.0:1.0);
	vec2 lane_at = vec2(mod(avenue_uv.x+11.5,23.0)-11.5,avenue_uv.y);
	float course = mineral_hash(vec2(floor(avenue_uv.x/23.0+0.5),floor(avenue_uv.y/23.0))+21.3);
	vec3 wheels = wheel_wear(lane_at,grit,close)*shine_mask;
	float tire = wheels.y;
	float rut_fill = 0.41*wheels.y+0.73*wheels.x;
	// A finer asphalt scan breaks up the coarser exposed aggregate. Old
	// sections bleach warm while a relaid strip keeps a cooler bitumen cast.
	vec2 fine_uv = cross_grain(p)*0.307 - drift*0.32;
	float chips = aggregate_relief(resurfaced,fine_uv);
	float age = mineral_field(p*0.029+vec2(4.0,8.0));
	float weather = smoothstep(0.18,0.81,age+drift.x*0.49+0.056*patches);
	vec3 patchwork = patch_course(lane_at,23.0,course,patches+grit+chips,pixel)*shine_mask;
	vec3 wear_detail = bitumen_wear(lane_at,pixel,shine_mask,wheels,patchwork,weather);
	rut_fill = clamp(rut_fill+.36*wear_detail.x,0.,1.16);
	float repair_fill = patchwork.x;
	float repair_edge = patchwork.y;
	vec4 stones = road_stone(p,road_dx,road_dy);
	vec3 faults = surface_breaks(p,max(length(road_dx),length(road_dy)));
	faults *= (1.-.94*repair_fill)*(.61+.39*weather);
	float prints = wheel_contact(lane_at,pixel,course,shine_mask)*(1.-.63*repair_fill);
	float fine = max(repair_fill,smoothstep(0.29,0.78,1.0-weather+0.34*drift.y));
	vec3 new_mix = vec3(0.237,0.252,0.277)*(1.0+.86*chips+0.24*grit+0.108*patches);
	asphalt *= mix(vec3(0.96,0.97,0.98),vec3(1.15,1.065,0.95),weather);
	asphalt = mix(asphalt,new_mix,0.81*fine);
	asphalt *= 1.0 - repair_fill*0.12 - repair_edge*0.32 + patchwork.z*0.068;
	// The centre of the lane collects oil, the tyre paths buff the high
	// stones smooth and displace lighter grit out to their shoulders.
	float lane_oil = 1.0-smoothstep(0.15,0.59,abs(across-2.12+0.11*drift.y));
	float dirt = mineral_field(avenue_uv*vec2(4.2,0.27));
	asphalt *= 1.0-(0.213*rut_fill-0.063*wheels.z+0.085*lane_oil*dirt*shine_mask)*(1.0-0.54*repair_fill);
	float join = abs(across-3.29+0.07*patches+grit*0.018);
	float rolled = (1.0-smoothstep(0.014,0.036+min(0.04,pixel*0.41),join))*shine_mask;
	asphalt *= 1.0-rolled*close*(0.069+0.122*dirt)*(1.0-repair_fill);
	vec2 junction = floor((p + 11.5) / 23.0);
	vec2 from_center = p - junction * 23.0;
	float seed = grain(junction + vec2(23.0, 46.0));
	float approach = smoothstep(3.8, 5.0, along) * (1.0 - smoothstep(8.0, 11.0, along));
	float braking = (1.0 - smoothstep(0.07, 0.37, abs(across - 1.32)));
	braking += (1.0 - smoothstep(0.07, 0.32, abs(across - 2.95)));
	float stopping = smoothstep(0.19,0.86,0.56*seed+0.44*dirt);
	braking *= approach*stopping*(0.4+0.6*smoothstep(0.1,0.65,pebbles));
	vec2 crack = vec2(from_center.x + 0.9, from_center.y - (seed * 2.2 - 1.1));
	float seal = sealed_crack(crack, seed * 23.0) * smoothstep(0.26, 0.58, seed);
	// A ragged lengthwise split with a diagonal fork. Vary its offset by
	// block, keep it off the lane markers, and damp it at subpixel sizes.
	float seam_seed=fract(course*4.396+sign(lane_at.x)*0.13);
	float lateral=across-mix(0.59,3.51,seam_seed);
	float weave=0.14*patches+0.094*(dust-0.5)+grit*0.067;
	float split=abs(lateral+weave);
	float fork=abs(lateral-weave-(0.17+0.46*course)*(along-8.13));
	fork += max(0.0,abs(along-8.81)-0.74);
	float seam = min(split,fork);
	float sealed = (1.0-smoothstep(0.009,0.031+min(0.025,pixel*0.31),seam)) * close;
	float taper = smoothstep(4.9,6.65,along)*(1.0-smoothstep(9.44,11.5,along));
	seal = max(seal,sealed*taper*step(0.43,seam_seed))*(1.0-repair_fill);
	float apron = smoothstep(3.76,4.46,across)*shine_mask;
	float concrete = smoothstep(4.13,4.17,across);
	asphalt=mix(asphalt,vec3(0.366,0.348,0.315)*gravel,concrete*apron*0.81);
	float gutter_joint = 1.0-smoothstep(0.011,0.03,abs(across-4.145+grit*0.019));
	float sections = abs(fract(avenue_uv.y/2.885+0.028*grit)-0.5);
	float channel_joint = (1.0-smoothstep(0.003,0.011+min(pixel,0.062)*0.15,sections))*close;
	asphalt *= 1.0-shine_mask*close*0.51*gutter_joint-concrete*apron*channel_joint*0.45;
	float silt = smoothstep(3.77,4.47,across+grit*0.37+patches*0.13)*dirt*shine_mask;
	asphalt = mix(asphalt,vec3(0.49,0.387,0.271)*gravel,silt*0.33);
	// Pairs of curved scrub marks left by turns across the intersection.
	vec2 turn=abs(from_center)-vec2(5.4);
	float arc=abs(abs(length(turn)-4.7)-0.81);
	float turn_track=(1.0-smoothstep(0.034,0.19,arc)) * (1.0-smoothstep(3.0,5.26,along));
	float compression=smoothstep(0.16,0.67,seed+0.18*patches);
	asphalt*=1.0-turn_track*compression*(0.08+0.11*dust)*step(0.0,-from_center.x*from_center.y);
	vec2 stain_uv = (from_center - vec2(seed * 2.6 - 1.3, 0.55)) * vec2(0.62, 0.92);
	float stain = 1.0 - smoothstep(0.25, 1.2, length(stain_uv) + patches * 0.10);
	float traffic_wear = paved_lot ? 0.0 : 1.0;
	float shoulder_distance = abs(across - 4.018);
	float feather = min(0.16, fwidth(across));
	float keyline = 1.0 - smoothstep(0.035, 0.071 + feather, shoulder_distance);
	vec4 fines=road_fines(p,pixel,shoulder);
	float broken=stress.r*(1.-.88*repair_fill);
	float weathered=stress.g*(1.-.79*repair_fill);
	asphalt*=1.+fines.z*.63*(1.-.57*seal);
	asphalt*=1.+(.214*bed.r-.175*bed.g)*(1.-.64*seal-.17*tire);
	asphalt*=1.-.51*broken-.12*weathered+.174*(stress.b-.5);
	asphalt *= 1.0+.18*wear_detail.z-.16*wear_detail.x-.23*wear_detail.y;
	asphalt *= 1.+(.59*stones.z+.074*stones.w)*(1.-.51*tire);
	asphalt *= max(.28,1.-dot(faults,vec3(.55,.38,.49))-.18*prints);
	float wear = (1.0-fines.w)*smoothstep(0.0,0.46,0.28+0.49*chips+0.52*grit+pebbles*0.125-0.13*weather);
	keyline *= traffic_wear * smoothstep(5.1, 5.26, along) * (1.0 - smoothstep(0.08, 0.22, feather));
	asphalt = mix(asphalt, vec3(0.89, 0.84, 0.72), keyline * (0.19 + 0.47 * wear));
	asphalt *= 1.0 - smoothstep(4.21, 4.48, across) * 0.38 * traffic_wear;
	asphalt *= 1.0 - traffic_wear * (braking * 0.24 + seal * 0.59 + stain * 0.23);
	vec2 trench = utility_trench(from_center, seed, patches) * traffic_wear;
	float trench_fill = trench.x;
	float trench_seal = trench.y;
	asphalt *= 1.0 - trench_fill * (0.18 + pebbles * 0.09) - trench_seal * 0.31;
	float pools = 0.0;
	if (wetness*road*flatness>0.0) pools = standing_water(p,drift,wheels.x,shoulder,grit,pixel);
	pools = max(pools, trench_fill * (0.46 + patches * 0.15));
	vec2 drain_offset = mod(p - storm_drain_offset + 11.5, 23.0) - 11.5;
	float drain_pool = 1.0 - smoothstep(0.23, 1.0, length(drain_offset * vec2(1.3, 0.62)) + patches * 0.07);
	float gutter_runoff = 0.0;
	// The iron hardware is already placed by the city. Match the actual
	// frame dimensions with a recessed saw cut and runoff discoloration.
	vec2 frame_at = abs(drain_offset)-vec2(0.27,0.355);
	float frame = max(frame_at.x,frame_at.y);
	vec2 lid_at = mod(p-vec2(1.7,11.5)+11.5,23.0)-11.5;
	float cover = length(lid_at)-0.421;
	float collar = min(frame,cover)+0.028*grit;
	float rim = (1.0-smoothstep(0.0,0.047,abs(collar)))*traffic_wear*close;
	float bedding = (1.0-smoothstep(0.047,0.16,abs(collar+0.011*patches)))*traffic_wear*close;
	asphalt *= 1.0-0.51*rim-0.14*bedding;
	float oxides = drain_pool*traffic_wear*close*(0.2+0.8*dust);
	asphalt *= vec3(1.0,1.0-0.23*oxides,1.0-0.39*oxides);
	if (!paved_lot) {
		float along_gutter = abs(drain_offset.y);
		float channel = abs(drain_offset.x - sin(drain_offset.y * 1.7) * 0.055);
		gutter_runoff = (1.0 - smoothstep(0.035, 0.19, channel)) * (1.0 - smoothstep(1.3, 4.4, along_gutter));
		// Crown the road between junctions. Rain collects in the worn
		// tracks and follows the camber to the joint at the curb.
		float crown=(1.-smoothstep(.51,3.81,across))*shine_mask;
		float rut=smoothstep(.18,.83,rut_fill+.11*patches);
		float broken_edge=smoothstep(.31,.74,.42+.46*patches+.31*grit+.25*bed.r);
		float porous=clamp(.26+.53*crown+.22*weathered-.33*rut-.37*broken_edge,0.,.9);
		pools*=1.-porous;
		float curb_runoff=1.-smoothstep(.054,.284,abs(across-4.237+patches*.075));
		pools=max(pools,curb_runoff*shine_mask*(.49+.46*broken_edge));
		pools=max(pools,broken_edge*max(.53*rut,.61*trench_fill));
		pools = max(pools, max(drain_pool * 0.88, gutter_runoff * 0.63));
	}
	// Pockets in the aggregate fill faster than the raised chips.
	pools = clamp(pools-scan.b*0.11,0.0,1.0);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Rain settles in the open chips and recedes first on high repairs.
	pools=clamp(pools+4.*pools*(1.-pools)*(.227*bed.g-.168*(stress.b-.5)),.0,1.);
#endif
	pools=pooled_rain(pools,faults,stones,repair_edge);
	float wet = mix(wetness,smoothstep(.025,.592,wetness),pools) * road * flatness;
	vec3 wavefront = water_rings(p,pixel,pools*wet);
	float rings = wavefront.z;
	vec2 ripple_normal = wavefront.xy*0.046;
	asphalt *= 1.0 - wet * (0.19 + 0.42 * pools);
	float flow = 0.5 + 0.5 * sin(abs(drain_offset.y) * 13.0 + TIME * 5.0);
	asphalt += vec3(0.015, 0.024, 0.031) * wet * gutter_runoff * flow;
	ALBEDO = mix(vec3(0.22, 0.29, 0.22) * (0.89 + pebbles * 0.22), asphalt, road);
	ALBEDO *= street_shadow(p) * (1.0 - 0.34 * smoothstep(3.88, 4.52, across) * traffic_wear);
	ALBEDO = art_color(ALBEDO);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Recover the local aggregate contrast lost to sky fill. Let water,
	// polished tracks and fresh sealant retain their smoother finish.
	float mineral = mix(grit+0.55*rock,chips,fine);
	float dry_stone = road*(1.0-wet*pools)*(1.0-rut_fill*0.48)*(1.0-seal);
	ALBEDO *= 1.0 + clamp(mineral*0.43,-0.18,0.214)*dry_stone;
	vec4 grit_detail=aggregate_grit(p,road_dx,road_dy);
	// The base course carries patch colour. Resolve the smaller fractured
	// stones separately underfoot, with less contrast on compressed runs.
	float face_detail=1.-smoothstep(.0031,.018,pixel);
	float basalt = 1.+clamp(grit_detail.z*1.96-.25*grit_detail.w,-.72,.95);
	float grade = .21*(quarry-.47)-.72*mineral*face_detail+.063*face_detail;
	ALBEDO*=1.+(basalt-1.+grade)*dry_stone;
	ALBEDO*=vec3(1.032,1.008,.974);

#endif
	float exposed = road*(1.0-wet*pools)*(1.0-0.66*fine);
	ALBEDO *= 1.0 + (0.43*scan.r+0.253*scan.b)*exposed;
	AO = clamp(1.0+min(0.0,scan.r)*exposed-0.28*rim-0.14*repair_edge-.29*faults.x-.19*faults.y,0.47,1.0);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 grit_normal=textureGrad(street_normal,stone_uv,road_dx/5.9,road_dy/5.9).rgb;
	if(blend>.001) {
		vec2 turned = textureGrad(street_normal,rotated,du,dv).rg;
		grit_normal.xy=mix(grit_normal.xy,vec2(1.-turned.y,turned.x),blend);
	}
	grit_normal.xy=mix(grit_normal.xy,vec2(.5),face_detail*.49);
	grit_normal.xy+=grit_detail.xy*.91*dry_stone;
	AO*=1.-.245*grit_detail.w*dry_stone;
#else
	vec3 grit_normal = texture(street_normal, stone_uv).rgb;
#endif
	grit_normal.xy += (texture(street_normal,p/13.4-drift*0.11).xy-0.5)*0.64;
	grit_normal = mix(grit_normal,unrotate_grain(texture(resurfaced_normal,fine_uv).rgb),fine*0.77);
	grit_normal.xy+=.78*stones.xy;
	float polish = clamp(.42*faults.z+.13*prints+rut_fill*0.21+trench_seal*0.44+repair_edge*0.35+seal*0.46,0.0,0.8);
	float depth=broken_height(faults)+.0026*repair_edge-.0014*prints;
	vec2 slope=planar_slope(road_dx,road_dy,depth+bed.b*.00106-bed.g*.00092-.0038*broken-.00171*weathered-.0025*wear_detail.y+.0012*wear_detail.z);
	grit_normal.xy=mix(grit_normal.xy+fines.xy*.71+vec2(-slope.x,slope.y)*.41,vec2(.5),polish);
	NORMAL_MAP = mix(grit_normal, vec3(vec2(0.5) + ripple_normal, 1.0), wet * pools);
	NORMAL_MAP_DEPTH = mix(0.85, 0.36, wet * pools);
	// Preserve fine grazing highlights without turning smooth wheel paths
	// and bitumen edges into bright strips at low sun angles.
	SPECULAR = mix(0.26,0.36,wet);
	ROUGHNESS = mix(0.86+grit*0.18-rut_fill*0.069, mix(0.47, 0.15, pools), wet) - (seal * traffic_wear + trench_seal) * mix(0.079, 0.05, wet);
	ROUGHNESS = clamp(ROUGHNESS + (scan.g-0.31*scan.b+.17*bed.g-.091*bed.r+.19*weathered)*exposed - (.13*faults.z+.048*prints+.073*stones.w+fine*0.055+repair_edge*0.061+0.016*wheels.x+.062*wear_detail.x-.084*wear_detail.z)*(1.0-wet),0.11,0.98);
	float breakup = (0.45 + 0.55 * pools) * (0.76 + 0.24 * patches + rings * 0.09);
	EMISSION = rear_road_light(p, wet, breakup) + front_road_light(p, wet, breakup);
	// Intersect the view reflection with the nearest row of shopfronts.
	// Rain breaks the lit windows into vertical streaks on both street axes.
	vec3 mirrored = vec3(0.0);
	if (gas_rt && wet > 0.01) {
		// Small bits of open aggregate cannot resolve the ray image.
		// Keep nearby rough asphalt lit by headlights and sky fill.
		float clarity=smoothstep(.053,.36,pools);
		float horizon=smoothstep(12.,31.,length(road_eye));
		float visible_image=max(clarity,.49*horizon);
		if(visible_image>.0){
			mirrored = mirror_road(vec3(p.x,0.0,p.y),-normalize(road_eye),vec3(0.0,1.0,0.0),
					grit_normal.xy-0.5, wavefront, pools) * (wet*visible_image);
		}
	} else if (wet > 0.0 && !paved_lot && !live_reflections) {
		vec3 ray = mat3(INV_VIEW_MATRIX) * -normalize(VIEW);
		vec2 street_ray = lane.x < lane.y ? ray.xz : ray.zx;
		vec2 avenue = lane.x < lane.y ? p.xy : p.yx;
		float side = mod(avenue.x + 11.5, 23.0) - 11.5;
		float travel = min(80.0, (6.5 - side * sign(street_ray.x)) / max(0.01,abs(street_ray.x)));
		vec2 wall = vec2(avenue.y + street_ray.y * travel, -ray.y * travel);
		wall += vec2(patches + rings * 0.6, pebbles * 1.9 + patches * 0.8);
		float height = 5.0 + 11.0 * grain(vec2(floor(wall.x / 23.0), floor(avenue.x / 23.0)));
		float house = (1.0 - smoothstep(4.5, 5.9, abs(mod(wall.x,23.0)-11.5))) * (1.0 - smoothstep(height-2.0,height,wall.y));
		vec2 window_uv = wall * vec2(0.45,0.36);
		float w = max(abs(fract(window_uv.x)-0.5),abs(fract(window_uv.y)-0.5));
		float glass = (1.0 - smoothstep(0.17,0.36,w)) * house;
		float warm = step(0.48,grain(floor(window_uv)));
		vec3 glow = mix(vec3(0.14,0.52,0.92),vec3(1.0,0.48,0.19),warm);
		vec3 reflected = (night ? vec3(0.06,0.05,0.17) : vec3(0.48,0.61,0.80)) * (1.0 - house * 0.86);
		reflected += (night ? glow * 1.7 : vec3(0.25,0.36,0.47)) * glass;
		EMISSION += reflected * wet * (0.05 + 0.32 * pools) * (0.7 + 0.3 * pebbles) * smoothstep(-0.95,-0.09, ray.y);
	}
	if (night && !paved_lot) {
		// Spill from the alternating cool and warm signs above the curb.
		float axis = lane.x < lane.y ? p.y : p.x;
		float band = mod(axis, 23.0) - 11.5;
		float glow = 1.0 - smoothstep(0.0, 4.9, abs(band));
		float cold = step(0.5, grain(floor((p + 11.5) / 23.0)));
		vec3 tint = mix(vec3(0.98, 0.16, 0.52), vec3(0.05, 0.83, 1.0), cold);
		EMISSION += tint * glow * smoothstep(0.5, 4.7, across) * 0.145;
		if (wet > 0.0 && !gas_rt && !live_reflections) {
			float flicker = 0.73 + 0.19 * sin(across * 83.0 + patches * 21.0) + rings * 0.25;
			float stripe = cos(band * 4.27 + patches * 0.48);
			EMISSION += tint * glow * (flicker + stripe * 0.33) * breakup * smoothstep(0.0, 4.0, across) * 0.46;
		}
	}
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Restrict sharp reflections to standing water. The porous sections
	// still scatter the light, with lower grain contrast inside each pool.
	ROUGHNESS = clamp(mix(ROUGHNESS, mix(0.62,0.114,pools),wet * 0.70),0.10,1.0);
	EMISSION *= live_reflections ? 0.42 : 0.58;
#endif
	EMISSION += mirrored + art_color(vec3(0.30,0.39,0.51))*rings*0.66;
	if(gas_city_power.x>.5)EMISSION*=mix(.051,1.48,lamp_supply(p));
}




