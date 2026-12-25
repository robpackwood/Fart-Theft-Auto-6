shader_type spatial;
#include "res://scripts/formed_concrete.gdshaderinc"
#include "res://scripts/planar_slope.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/street_shadows.gdshaderinc"

#include "res://scripts/surface_grain.gdshaderinc"
#include "res://scripts/surface_relief.gdshaderinc"
#include "res://scripts/ground_weather.gdshaderinc"
uniform sampler2D cement_fines : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cement_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_height : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pebble : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/rain_puddles.gdshaderinc"
uniform vec2 facade_shadow_offset = vec2(0.0);
uniform float facade_shadow_strength = 0.29;
uniform bool facade_shade = false;
varying vec3 world_at;
varying vec3 lot_at;
varying vec3 face;

float slab_hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(29.41, 95.67))) * 43758.5453);
}

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lot_at = VERTEX;
	face = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float top = abs(face.y);
	vec2 wall_at = vec2(abs(face.x) > 0.5 ? world_at.z : world_at.x, world_at.y);
	vec2 p = top>.68 ? world_at.xz : wall_at;
	vec3 brush=broom_marks(p,dFdx(p),dFdy(p));
	float footprint = max(length(dFdx(p)), length(dFdy(p)));
	vec2 drift = ground_drift(p);
	float grit_relief=aggregate_relief(pebble,(p-drift)/7.15);
	vec3 scan;
	vec2 stone_uv = scan_surface(concrete_height,concrete_arm,(p+drift)/2.75,
		top*floor_slope(CAMERA_POSITION_WORLD-world_at),
		vec3(0.967,0.862,0.619),vec3(6.5,4.6,2.59),0.0039,scan);
	float stone_relief=aggregate_relief(concrete,stone_uv);
	float stains=mineral_field(p*1.71)+mineral_field(p*4.76)*0.42;
	vec3 aggregate=vec3(0.476,0.478,0.485)*(0.85+stains*0.18+grit_relief*1.42+stone_relief*0.57);
	// Eight slabs span the 14-metre pavement. Each row terminates at the curb.
	vec2 slab_coordinates = (lot_at.xz + 0.5) * 8.0;
	vec2 seam_position = fract(slab_coordinates);
	vec2 edges = min(seam_position, 1.0 - seam_position);
	float joint_width = clamp(footprint / 1.75, 0.001, 0.032);
	// A narrow saw cut in each slab, with a wider sealed expansion gap
	// every fourth pour. Keep distant joins from becoming dark bands.
	vec2 pitch = min(mod(slab_coordinates,4.0),4.0-mod(slab_coordinates,4.0));
	float expansion = 1.0-smoothstep(0.026,0.059,min(pitch.x,pitch.y));
	float kerf = 0.0062+0.0051*expansion;
	float to_joint = min(edges.x,edges.y)+grit_relief*0.005;
	float detail = 1.0-smoothstep(0.029,0.16,footprint);
	float joint = (1.0-smoothstep(kerf-joint_width,kerf+joint_width,to_joint))*top*detail;
	// Follow the rolled 330 mm corner, including the expansion joint.
	vec2 end = abs(lot_at.xz)*14.-vec2(6.67);
	float inset = .33-length(max(end,vec2(0.)))-min(0.,max(end.x,end.y));
	float curb = 1.-smoothstep(.245,.269,inset+grit_relief*.009);
	float oil = smoothstep(0.72,0.97,stains+0.32*drift.y+grit_relief*0.63);
	vec2 block = floor(world_at.xz / 23.0);
	vec2 slab = floor(slab_coordinates) + block * 8.0;
	float shade = slab_hash(slab);
	float grit = clamp(0.45+1.93*grit_relief+0.78*stone_relief,0.0,1.0);
	float chip = smoothstep(0.41,0.73,grit+0.18*(stains-0.65))*(1.0-smoothstep(kerf,kerf+0.022,to_joint))*top*detail;
	float condition = slab_hash(slab + vec2(13.0, 47.0));
	// Fresh cement still has a pale, fine surface. Expose the coarser
	// stone beneath it unevenly as a section of sidewalk wears through.
	float fines = 1.0-smoothstep(0.12,0.74,condition+drift.x*0.51+0.19*(stains-0.67)+0.27*grit_relief);
	vec2 cast_uv = cross_grain(p)*0.58;
	vec2 cast_at = cast_uv+vec2(shade,condition);
	vec2 cast_dx = dFdx(cast_uv);
	vec2 cast_dy = dFdy(cast_uv);
	vec3 fresh = textureGrad(cement_fines,cast_at,cast_dx,cast_dy).rgb;
	vec3 fine_normal = unrotate_grain(textureGrad(cement_normal,cast_at,cast_dx,cast_dy).rgb);
	float curb_band = curb * top;
	float curb_distance = inset / 14.;
	float vertical_scuff = (1.0 - top) * (1.0 - smoothstep(0.045, 0.13, world_at.y));
	float curb_shoulders = (1.0 - smoothstep(0.001, 0.016, curb_distance)) * top;
	float scrape_axis = abs(lot_at.x) >= abs(lot_at.z) ? lot_at.z : lot_at.x;
	float run = scrape_axis*14.0;
	float salt = mineral_hash(block+vec2(sign(lot_at.x),sign(lot_at.z))*3.7);
	float side_height = mix(world_at.y-0.14,curb_distance*14.0,top);
	float scrape_band = mineral_field(vec2(run*2.4+salt*11.0,18.0*side_height));
	float scored = mineral_field(vec2(run*0.95,side_height*54.0+salt*7.3));
	float along_edge = run+1.84*salt+0.38*side_height;
	float impact = smoothstep(0.5,0.78,mineral_field(vec2(along_edge*0.98,salt*17.4)));
	float dragged = impact*max(vertical_scuff,curb_shoulders)*(0.71*scored+0.29*scrape_band)*detail;
	float joint_dist = abs(fract(run/1.75+grit_relief*0.005+0.25)-0.5)*1.75;
	float curb_slot = (1.0-smoothstep(0.004,0.013+min(footprint,0.02),joint_dist))*curb*detail;
	float tire_scuff = max(vertical_scuff, curb_shoulders * 0.62) * smoothstep(0.43, 0.83, grit * 0.43 + scrape_band * 0.57);
	float spall = max(curb_band * 0.66, vertical_scuff) * smoothstep(0.51, 0.72, grit) * smoothstep(0.44, 0.76, scrape_band);
	float patch = step(0.94, condition) * top * (1.0 - curb_band);
	vec2 crack_at = mix(seam_position, seam_position.yx, step(0.5, shade));
	float crack_center = mix(0.22, 0.76, shade)
		+ sin(crack_at.x * 15.0 + shade * 9.0) * 0.042
		+ sin(crack_at.x * 37.0) * 0.012 + 0.047*grit_relief + 0.012*stains;
	float crack_distance = abs(crack_at.y - crack_center);
	float crack = (1.0 - smoothstep(0.003, 0.008 + joint_width, crack_distance))
		* smoothstep(0.54, 0.73, condition) * (1.0 - patch) * top;
	crack *= (1.0 - smoothstep(0.026, 0.10, footprint)) * (1.0 - curb_band);
	vec3 cement = aggregate * vec3(1.19,1.14,1.13)*cement_tint(block,shade)*(1.0-oil*0.094);
	vec3 repair = mix(vec3(0.43, 0.41, 0.37), aggregate * vec3(1.03, 0.98, 0.87), 0.57);
	cement = mix(cement, repair, patch * 0.76);
	cement = mix(cement, aggregate * vec3(0.98, 0.92, 0.82), curb * 0.54);
	cement = mix(cement, cement * 0.57 + vec3(0.04, 0.035, 0.028), tire_scuff * 0.64);
	cement = mix(cement, vec3(0.49, 0.45, 0.38) * (0.75 + grit * 0.32), spall * 0.58);
	// Painted curb ends mark the approach to a crossing.
	float stop_zone = smoothstep(0.235, 0.24, abs(scrape_axis));
	vec3 curb_paint = mix(vec3(0.96, 0.87, 0.72), vec3(0.95, 0.29, 0.22), stop_zone);
	cement = mix(cement, curb_paint, curb * (0.84 - joint * 0.26 - tire_scuff * 0.32));
	float curb_joint=(1.0-smoothstep(0.006,0.016+min(0.022,footprint),abs(curb_distance*14.0-0.262+0.008*grit_relief)))*detail;
	float eroded=smoothstep(0.48,0.84,grit+0.18*(stains-0.67));
	float brake_dust = curb*(1.-smoothstep(-.015,.099,world_at.y));
	float score = smoothstep(.21,.82,.60*scored+.41*scrape_band+grit_relief*.65);
	cement *= 1.+.23*curb*grit_relief-.19*brake_dust;
	cement = mix(cement,aggregate*vec3(.82,.79,.72),max(vertical_scuff,curb_shoulders)*impact*score*.46);
	cement=mix(cement,aggregate,(eroded+0.53*spall)*curb*0.61);
	cement *= 1.0-0.46*curb_slot;
	cement = mix(cement,vec3(0.141,0.139,0.132)*(0.87+grit*0.32),dragged*0.86);
	// Grit darkens recesses. The flush apron is scrubbed by tyres.
	float dust = (1.0-smoothstep(0.011,0.083,to_joint))*top*(0.044+0.083*oil);
	cement *= 1.0-dust-0.21*vertical_scuff*stains;
	float lip=smoothstep(0.007,0.014+joint_width,edges.x)-smoothstep(0.022,0.042+joint_width,edges.x);
	float rim=smoothstep(0.007,0.014+joint_width,edges.y)-smoothstep(0.022,0.042+joint_width,edges.y);
	vec2 bevel = vec2(lip,rim)*sign(seam_position-0.5)*detail*top;
	cement *= 1.0+(bevel.x+bevel.y)*0.065-0.38*curb_joint*top;
	float pooled = 0.0;
	float runoff = 0.0;
	// Gas City's film reservoir drains after the rain has passed. Raised
	// slabs lose their thin sheet before the water in the saw cuts.
	float damp=smoothstep(.0,.76,wetness);
	if (wetness>.0) {
		// Water collects in irregular patches against the joints and curb.
		float drainage=mineral_field(p*.91+.32*drift)*.563+stains*.214;
		drainage+=.171*mineral_field(p*3.71)+.041*grit_relief;
		float damp_edge = 1.0 - smoothstep(0.022, 0.14, min(edges.x, edges.y));
		float low_spot=.119*(.5-condition)+.141*(.5-scan.b)+.048*brush.g;
		float basin=drainage+low_spot+damp_edge*.158+curb_band*.079;
		float shore=.571+.305*(1.-wetness);
		float lip_width=.039+min(.109,footprint*.66);
		pooled=top*smoothstep(shore-lip_width,shore+lip_width,basin);
		pooled*=smoothstep(.0,.61,wetness)*(.925+.075*max(damp_edge,curb_band));
		vec2 drip_at = wall_at * vec2(5.4, 0.72);
		float drip_detail = 1.0 - smoothstep(0.024, 0.11, footprint);
		runoff = damp * (1.0 - top) * drip_detail * smoothstep(0.31, 0.58, texture(concrete, drip_at).r);
	}
	ALBEDO = cement * (1.0 - joint * 0.46 - chip * 0.13 - crack * (.52+.2*damp));
	if (facade_shade) {
		vec2 ground = lot_at.xz * 14.0;
		vec2 footprint_edge = max(abs(ground) - vec2(4.51), vec2(0.0));
		float contact = 1.0 - smoothstep(0.01, 0.34, length(footprint_edge));
		vec2 shade_edge = max(abs(ground - facade_shadow_offset) - vec2(4.49), vec2(0.0));
		float shadow = 1.0 - smoothstep(0.01, 0.42, length(shade_edge));
		ALBEDO *= 1.0 - max(contact * 0.88, shadow * facade_shadow_strength) * top * 0.70;
	}
	ALBEDO *= street_shadow(world_at.xz) * (1.0 - .22*damp - pooled*.17 - runoff*.16);
	vec3 face_mix = mix(texture(concrete,stone_uv).rgb,fresh*0.76,fines);
	face_mix *= (1.0-0.17*oil-0.48*crack)*street_shadow(world_at.xz)*(.97-.35*damp-.13*pooled);
	ALBEDO = mix(art_color(ALBEDO),face_mix,0.42*top*(1.0-joint)*(1.0-curb));
	float bare = (1.0-pooled)*(1.0-joint);
	ALBEDO *= 1.0+bare*(0.48*scan.r + 0.33*scan.b);
	// Each separate pour weathers up to the saw cut. Add a pale
	// efflorescent border where the joint repeatedly wets and dries.
	float halo = smoothstep(.01,.033,to_joint)*(1.-smoothstep(.033,.138,to_joint));
	float alkali = halo*top*detail*bare*(1.-curb)*smoothstep(.22,.79,.53*stains+.47*condition);
	ALBEDO *= 1.+vec3(.127,.176,.214)*(shade-.5)*top*bare;
	ALBEDO *= 1.+alkali*vec3(.21,.185,.161);
	ALBEDO *= concrete_tone(brush,pooled);
	ALBEDO *= 1.-.14*brush.g*(curb_slot+joint+spall);
	AO = clamp(1.0+min(0.0,scan.r)*bare-0.26*joint-0.22*crack-0.23*curb_slot,0.52,1.0);
	vec3 face_normal = mix(texture(concrete_normal,stone_uv).rgb,fine_normal,0.76*fines);
	face_normal.xy += bevel*vec2(0.123,-0.123);
	float step_m=.00024*brush.r-.0011*brush.g+.00055*brush.b;
	face_normal.xy+=planar_slope(dFdx(p),dFdy(p),step_m)*vec2(-.34,.34);
	if(pooled>.001){
		vec3 waves=water_rings(world_at.xz,footprint,pooled);
		vec3 incident=normalize(world_at-CAMERA_POSITION_WORLD);
		EMISSION=film_light(world_at,incident,face_normal.xy-.5,waves,pooled)*.96;
		face_normal.xy=mix(face_normal.xy,.5+waves.xy*.049,pooled);
	}
	NORMAL_MAP=face_normal;
	float normal_detail = 1.0 - smoothstep(0.012, 0.06, footprint);
	NORMAL_MAP_DEPTH = (.62-.14*damp-.34*pooled) * normal_detail;
	float porous=.63+oil*.15+chip*.12+spall*.16-crack*.10+patch*.10;
	ROUGHNESS=mix(min(1.,.87+patch*.07+spall*.08),porous,damp)-pooled*.42-runoff*.17;
	ROUGHNESS = clamp(ROUGHNESS+bare*(scan.g-0.17*scan.b-0.08*fines+.14*brush.g+.081*brush.b)-0.15*dragged-0.12*expansion*joint,0.18,0.98);
}
