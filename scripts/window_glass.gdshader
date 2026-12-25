shader_type spatial;
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"

#include "res://scripts/glass_finish.gdshaderinc"
uniform bool night = false;
uniform bool offices = false;
uniform vec4 coating : source_color = vec4(1.0);
uniform bool sunset = false;
uniform bool rain = false;
global uniform vec4 gas_front;
varying vec3 pane_position;
varying vec3 world;
varying flat vec2 pane_size_m;
#include "res://scripts/coastal_reflection.gdshaderinc"

void vertex() {
	pane_position = MODEL_MATRIX[3].xyz;
	pane_size_m = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

#include "res://scripts/interior.gdshaderinc"
#include "res://scripts/after_hours.gdshaderinc"

void fragment() {
	float edge = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.0);
	float suite = room_lottery(floor(pane_position.xz * 2.0)+vec2(17.0, 9.0)*floor(pane_position.y));
	bool entrance = pane_size_m.x < 1.20 && pane_position.y < 1.8;
	float pane = smoothstep(0.08, 0.95, 1.0 - UV.y);
	vec2 pixel_m = fwidth(UV) * pane_size_m;
	float footprint_m = max(pixel_m.x, pixel_m.y);
	float quality = 1.0 - smoothstep(0.026, 0.12, footprint_m);
	// A small installation tilt and a shallow bow between the four
	// supports affect both the skyline and the specular highlight.
	vec2 centered = UV * 2.0 - 1.0;
	vec2 bow = centered * (1.0 - centered.yx * centered.yx);
	vec2 tilt = vec2(suite, fract(suite * 17.9)) - 0.5;
	vec2 deflection = (tilt * 0.004 + bow * (0.0026 + 0.0068 * suite)) * quality;
	vec3 film=glass_condition(UV*pane_size_m+pane_position.xz,min(UV,1.-UV)*pane_size_m,rain?1.:.0,distance(CAMERA_POSITION_WORLD,world));
	deflection+=vec2(film.x,-film.x*.43);
	vec3 pane_normal = normalize(NORMAL + TANGENT * deflection.x + BINORMAL * deflection.y);
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-normalize(VIEW), pane_normal);
	vec3 axis = abs(mat3(INV_VIEW_MATRIX) * NORMAL);
	float darkness=night?1.:gas_twilight;
	vec3 panorama=vec3(0.);
	if (!gas_rt) {
		panorama=coastal_glass(world,ray,sunset,night,rain);
		if (!night && darkness>0.) {
			panorama=mix(panorama,coastal_glass(world,ray,false,true,rain),darkness);
		}
	}
	vec3 tint=mix(vec3(.28,.73,.86),vec3(.97,.52,.43),sunset?1.-darkness:0.);
	vec3 blue = mix(vec3(0.10, 0.18, 0.28), vec3(0.33, 0.52, 0.62), pane);
	blue = mix(blue, panorama, gas_rt ? 0.0 : 0.79);
	vec2 lip = min(UV, 1.0 - UV);
	float bevel = 1.0 - smoothstep(0.0, 0.056, min(lip.x, lip.y));
	vec3 lamp = mix(vec3(1.0,0.67,0.32),vec3(0.63,0.83,0.93),step(0.87,suite));
	vec2 slope = -vec2(dot(VIEW,TANGENT), dot(VIEW,BINORMAL))/max(dot(VIEW,NORMAL),0.058);
	float aa = clamp(max(fwidth(UV.x),fwidth(UV.y))*0.67,0.002,0.11);
	float level = room_lottery(floor(pane_position.xz*0.085)+vec2(floor(pane_position.y),4.1));
	float occupied = step(offices?0.62:0.51,suite);
	float shift=tenant_light(darkness,level,suite);
	float lamp_power=occupied;
	float lights=occupied*.46;
	if (shift>0.) {
		vec4 illumination=pane_lamp(pane_position,suite,level,offices);
		lamp_power=illumination.a;
		if (entrance)lamp_power=max(.67,lamp_power);
		occupied=smoothstep(.0,.34,lamp_power);
		lamp=mix(lamp,illumination.rgb,shift);
		lights=mix(lights,occupied,shift);
	}
	float powered=mix(.91,.081+lamp_power*1.29,shift);
	// The stage artwork is 4:3, and these panes range from small shaft
	// lights to 2.01 m office windows. A change of window width should
	// expose more of the office, keeping the furniture at the same scale.
	float size_m=max(1.74,.867*pane_size_m.x);
	vec2 plane_m=vec2(1.333333,1.)*size_m;
	vec2 room_start=(vec2(UV.x,1.-UV.y)-.5)*pane_size_m/plane_m+.5;
	float blind=step(.71,suite)*step(.5,1.-UV.y);
	float room_lod=1.-smoothstep(.054,.178,footprint_m);
	vec3 room=lamp*(.46+.26*pane-.25*blind);
	float shade=0.;
	if(room_lod>.0){
		// The binormal points up on this BoxMesh. Looking upwards from the
		// street must intersect the ceiling above the sill.
		vec2 projected=slope*(offices?2.072:1.643)/plane_m;
		vec3 furnishings=suite_interior(room_start,projected,suite,level,lamp,offices,lights,aa);
		if (!entrance) {
			vec2 behind_glass=vec2(UV.x,1.-UV.y)+slope*.078/max(pane_size_m,vec2(.1));
			furnishings=window_shades(furnishings,behind_glass,suite,level,aa,offices,lamp,lights,shade);
			// Mask the room by the opening behind the glass. The near jamb
			// grows as the viewer walks past and the opposite one disappears.
			float throat=offices?.088:mix(.121,.184,level);
			vec2 inside=(vec2(UV.x,1.-UV.y)-.5)*pane_size_m+slope*throat;
			vec2 clear=.5*pane_size_m-abs(inside);
			float gap=min(clear.x,clear.y);
			float edge_aa=clamp(footprint_m*.91,.002,.09);
			float lining=1.-smoothstep(-edge_aa,edge_aa,gap);
			vec3 reveal=mix(vec3(.154,.151,.143),vec3(.347,.318,.277),
				step(.0,-inside.y)*step(clear.y,clear.x));
			reveal*=.73+.42*level;
			furnishings=mix(furnishings*(.69+.31*smoothstep(.0,.138,gap)),reveal,lining);
			shade=max(shade,lining);
		}
		room=mix(room,furnishings,room_lod);
		shade*=room_lod;
	}
	room *= powered;
	// Keep the rubber seal and recessed metal spacer the same width on
	// shopfronts and smaller windows. Fade into the bevel at a distance.
	vec2 lip_m = lip * pane_size_m;
	float rim_m = min(lip_m.x, lip_m.y);
	float seal_lod = 1.0 - smoothstep(0.012, 0.046, footprint_m);
	float aa_m = clamp(footprint_m * 0.62, 0.0006, 0.018);
	float gasket = 1.0 - smoothstep(0.014-aa_m, 0.014+aa_m, rim_m);
	float spacer = 1.0 - smoothstep(0.021-aa_m, 0.021+aa_m, rim_m) - gasket;
	gasket *= seal_lod;
	spacer *= seal_lod;
	float frost = 0.0;
	float weather = 0.0;
	if (footprint_m < 0.032) {
		vec2 glass_point = vec2(axis.z > axis.x ? world.x : world.z, world.y);
		float sill = 1.0 - smoothstep(0.0, 0.14, (1.0 - UV.y) * pane_size_m.y);
		float edge_dust = max(sill, 0.68 * (1.0 - smoothstep(0.009, 0.18, rim_m)));
		float dust = mineral_field(glass_point * vec2(28.0, 7.6));
		float speckle = 0.5;
		if (footprint_m < 0.009) {
			speckle = mix(mineral_field(glass_point * 138.0), 0.5, smoothstep(0.002, 0.009, footprint_m));
		}
		frost = smoothstep(0.41, 0.91, dust * 0.62 + speckle * 0.43) * edge_dust;
		frost *= 1.0 - smoothstep(0.009, 0.032, footprint_m);
		if (rain && footprint_m < 0.017) {
			vec2 flow = vec2(suite + dust * 0.57, TIME * (1.2 + 0.8 * suite));
			float streak = mineral_field(glass_point * vec2(58.0, 3.5) + flow);
			weather = smoothstep(0.63, 0.93, streak * 0.77 + dust * 0.26);
			weather *= sqrt(gas_front.y)*(1.0 - smoothstep(0.005, 0.017, footprint_m));
		}
	}
	float glancing = min(0.93,mix(offices?.54:.35,.17,shift)+edge*0.69-shade*0.13);
	vec3 reflected = art_color(blue);
	if (gas_rt) {
		reflected = mix(reflected, trace_city(world + ray * 0.10, normalize(ray), 0.061), 0.89);
	}
	if (offices) {
		// The oxide coating is visible at normal incidence. Near a
		// grazing angle the reflected sky dominates the dyed glass.
		float strength = (1.0-edge*0.66)*mix(.67,.41,shift);
		reflected *= mix(vec3(1.0),coating.rgb,strength);
		reflected += coating.rgb*mix(.16,.036,shift)*(0.55+0.45*pane);
		glancing = max(glancing,mix(.73,.32,shift));
	}
	if (shift>0. && !gas_rt && footprint_m<.17) {
		reflected+=opposite_windows(world,ray,mat3(INV_VIEW_MATRIX)*NORMAL,footprint_m)*.84*shift;
	}
	vec3 glass = mix(art_color(room), reflected, glancing);
	if (shift>0.) {
		float wash=ceiling_wash(vec2(UV.x,1.-UV.y),suite,aa);
		glass+=art_color(lamp)*lamp_power*(.112+.79*wash)*(1.-.7*shade)*shift;
		glass=mix(glass,reflected,.13*(1.-occupied)*shift);
	}
	glass *= mix(vec3(0.93,1.04,0.99),vec3(1.09,0.97,0.93),suite);
	glass = pane_finish(glass,film,reflected);
	glass += weather*0.071;
	glass = mix(glass,art_color(vec3(0.54,0.58,0.55)),frost*0.31);
	glass = mix(glass,art_color(tint),edge*0.08);
	glass *= (0.87+suite*0.21)*(1.0-bevel*(0.76-0.25*seal_lod));
	glass *= 0.53+0.47*smoothstep(0.01,0.19,UV.y);
	float jamb_occlusion=1.-smoothstep(.0,.082,rim_m);
	glass *= 1.-.29*jamb_occlusion*room_lod;
	glass = mix(glass, art_color(vec3(0.065, 0.079, 0.083)), gasket);
	glass = mix(glass, art_color(vec3(0.48, 0.53, 0.54)) * mix(.87,.36,darkness), spacer);
	NORMAL = pane_normal;
	ALBEDO = glass*0.31;
	EMISSION = glass*mix(.84,1.18,shift);
	METALLIC = 0.18 * (1.0 - gasket) + 0.56 * spacer;
	ROUGHNESS = mix(0.163 + film.y*.21 + frost * 0.31 - weather * 0.072, 0.74, gasket) + 0.14 * spacer;
	if(gas_city_power.x>.5){
		float current=city_supply(world);
		ALBEDO*=mix(.38,1.,current);
		EMISSION*=mix(.034,1.26,current);
	}
}
