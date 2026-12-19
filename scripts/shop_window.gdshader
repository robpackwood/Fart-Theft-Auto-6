shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"
uniform bool night = false;
uniform bool wet = false;
uniform vec2 live_window = vec2(-10000.);
uniform float stock_layout = 0.0;
uniform bool open_at_night = false;
varying vec3 pane_origin;
varying vec2 pane_uv;
varying vec3 street_at;
#include "res://scripts/coastal_reflection.gdshaderinc"

void vertex() {
	pane_origin = MODEL_MATRIX[3].xyz;
	// Retire just the two stand-in panes for the currently furnished shop.
	vec2 gap = abs(pane_origin.xz-live_window);
	if(abs(gap.x-2.6)<.03 && gap.y<.03) VERTEX=vec3(0.);
	street_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pane_uv = vec2(VERTEX.x, -VERTEX.y) + 0.5;
}

#include "res://scripts/dining_room.gdshaderinc"

void fragment() {
	vec3 tangent_view = vec3(dot(VIEW, TANGENT), dot(VIEW, BINORMAL), dot(VIEW, NORMAL));
	vec2 shift = clamp(tangent_view.xy / max(abs(tangent_view.z), 0.45), vec2(-1.0), vec2(1.0));
	vec2 glass_uv = pane_uv;
	vec2 p = glass_uv - shift * vec2(0.18, 0.27);
	float ceiling = smoothstep(0.78, 0.97, 1.0 - p.y);
	float variant = fract(sin(dot(floor(pane_origin.xz), vec2(32.7, 17.9))) * 43758.5453);
	vec3 room;
	if (stock_layout>2.5) {
		room=dining_room(glass_uv,shift,variant);
	} else {
		float rows = mix(3.0, 4.2, step(0.48, variant));
		float stock = stock_layout;
		vec2 shelf_uv = vec2(p.x * mix(8.0, 12.0, stock * 0.5) + variant, p.y * rows);
		float shelf = 1.0 - smoothstep(0.035, 0.07, abs(fract(shelf_uv.y) - 0.64));
		float item = fract(sin(dot(floor(shelf_uv), vec2(12.98, 78.23))) * 43758.5453);
		vec2 cell = fract(shelf_uv);
		float boxes = step(0.20, cell.x) * step(cell.x, 0.79) * step(mix(0.10, 0.42, item), cell.y) * step(cell.y, 0.63);
		if (open_at_night) {
			float stacked = step(0.69, item);
			float carton_y = cell.y + stacked * clamp(0.39 - cell.y, 0.0, 0.17);
			float taper = mix(0.36, 0.27, smoothstep(0.42, 0.58, carton_y));
			boxes = (1.0 - smoothstep(taper, taper + 0.025, abs(cell.x - 0.5)))
				* step(0.39 - stacked * 0.17, cell.y) * step(cell.y, 0.63) * step(0.17, item);
		} else if (stock == 1.0) {
			float shoulder = smoothstep(0.23, 0.40, cell.y);
			float bottle_width = mix(0.105, 0.24, shoulder);
			boxes = (1.0 - smoothstep(bottle_width, bottle_width + 0.03, abs(cell.x - 0.5)))
				* step(0.16, cell.y) * step(cell.y, 0.63);
		} else if (stock == 2.0) {
			boxes = step(0.14, cell.x) * step(cell.x, 0.86) * step(mix(0.34, 0.48, item), cell.y) * step(cell.y, 0.63);
		}
		float label = boxes * (1.0 - smoothstep(0.02, 0.035, abs(cell.y - 0.51)));
		float cap = 0.0;
		float highlight = 0.0;
		float rim = 0.0;
		if (stock == 1.0) {
			cap = boxes * (1.0 - smoothstep(0.202, 0.223, cell.y));
			label = boxes * smoothstep(0.405, 0.425, cell.y) * (1.0 - smoothstep(0.54, 0.56, cell.y));
			highlight = boxes * (1.0 - smoothstep(0.012, 0.058, abs(cell.x - 0.386))) * smoothstep(0.29, 0.46, cell.y);
		} else if (stock == 2.0) {
			float lid = mix(0.34, 0.48, item);
			rim = boxes * (1.0 - smoothstep(0.008, 0.022, min(abs(cell.y - lid - 0.012), abs(cell.y - 0.61))));
			highlight = boxes * (1.0 - smoothstep(0.02, 0.22, abs(cell.x - 0.36)));
		} else {
			label *= smoothstep(0.23, 0.29, cell.x) * (1.0 - smoothstep(0.70, 0.76, cell.x));
		}
		float diffused = 0.5 + 0.5 * cos(p.x*11.0+variant*9.0);
		room = mix(vec3(0.181, 0.118, 0.091), vec3(0.71, 0.44, 0.25), ceiling * 0.50 + shelf * 0.48 + diffused*0.13);
		vec3 package = mix(vec3(0.72, 0.16, 0.13), vec3(0.11, 0.68, 0.55), item);
		package = mix(package, vec3(0.46, 0.32, 0.17), step(0.72, item) * 0.65);
		if (open_at_night) {
			float fold_dist = abs(cell.y - 0.42);
			if (item >= 0.69) {
				fold_dist = min(fold_dist, abs(cell.y - 0.255));
			}
			float fold = 1.0 - smoothstep(0.009, 0.025, fold_dist);
			float stamp = 1.0 - smoothstep(0.075, 0.10, length((cell - vec2(0.5, 0.52)) * vec2(0.7, 1.4)));
			package = mix(vec3(0.51, 0.33, 0.18) + fold * 0.12, vec3(0.12, 0.31, 0.28), stamp * 0.85);
			label = 0.0;
		}
		float cylinder = 1.0 - 0.55*smoothstep(0.048,0.36,abs(cell.x-0.443));
		room = mix(room, package*cylinder, boxes * 0.94) + label * vec3(0.38, 0.31, 0.18);
		room = mix(room, vec3(0.48, 0.36, 0.22), cap * 0.76) + highlight * vec3(0.10, 0.13, 0.10);
		room = mix(room, vec3(0.45, 0.46, 0.42), rim * 0.55);
		// Price cards sit on the front edge of the shelf, ahead of the stock.
		vec2 rail_uv = (glass_uv - shift * 0.072) * vec2(mix(8.0, 12.0, stock * 0.5), rows);
		rail_uv.x += variant;
		vec2 rail_cell = fract(rail_uv);
		float rail_detail = 1.0 - smoothstep(0.12, 0.48, max(fwidth(rail_uv.x), fwidth(rail_uv.y)));
		float fascia = (1.0 - smoothstep(0.023, 0.055, abs(rail_cell.y - 0.69))) * rail_detail;
		float card = (1.0 - smoothstep(0.17, 0.23, abs(rail_cell.x - 0.51))) * fascia;
		float print_line = (1.0 - smoothstep(0.008, 0.022, abs(rail_cell.y - 0.69))) * card;
		vec3 rail = mix(vec3(0.20, 0.16, 0.13), vec3(0.56, 0.49, 0.34), card * 0.8);
		room = mix(room, rail * (1.0 - print_line * 0.42), fascia * 0.9);
		if (stock == 2.0 && !open_at_night) {
			// Two front-loading washing machines with tumbling shirts behind
			// convex portholes. Their drums move at slightly different speeds.
			vec2 machine = glass_uv - shift * vec2(0.098,0.151);
			vec2 bay = vec2(fract(machine.x * 2.0) - 0.5, machine.y - 0.616);
			float body = (1.0 - smoothstep(0.457, 0.47, abs(bay.x))) * smoothstep(0.27, 0.285, machine.y);
			vec3 finish = mix(vec3(0.27, 0.45, 0.52), vec3(0.79, 0.90, 0.83), smoothstep(-0.2, 0.30, -bay.y));
			float casing = 1.0 - smoothstep(0.378,0.46,abs(bay.x));
			finish *= 0.60+0.40*casing;
			float controls = 1.0-smoothstep(0.053,0.063,abs(bay.y+0.245));
			vec2 dial = bay - vec2(0.29, -0.246);
			float buttons = step(0.034,length(vec2(fract(dial.x*7.9)-0.5,dial.y*6.8)));
			finish = mix(finish, vec3(0.032,0.078,0.115), controls);
			float readout = step(abs(bay.x+0.265),0.094)*step(abs(dial.y),0.026);
			finish += vec3(0.37,0.94,0.69)*readout*step(0.39,fract(dial.x*52.0));
			finish += vec3(0.57,0.42,0.21)*buttons*step(abs(dial.y),0.013)*step(0.78,fract(dial.x*14.7))*step(abs(bay.x),0.14);
			float steel = 0.58+0.36*cos(atan(dial.y,dial.x+0.0001)*3.0);
			finish = mix(finish, vec3(steel), 1.0-smoothstep(0.046,0.053,length(dial)));
			bay.y = (bay.y - 0.114) * 1.09;
			float r = length(bay);
			float metal = 0.57 + 0.31*cos(atan(bay.x,bay.y+0.0001)*4.0) + 0.11*cos(r*302.0);
			finish = mix(finish, vec3(0.08, 0.14, 0.21), 1.0 - smoothstep(0.291, 0.302, r));
			finish = mix(finish, vec3(0.83, 0.93, 0.92)*metal, 1.0 - smoothstep(0.254, 0.262, r));
			float phase = atan(bay.y, bay.x + 0.0001) + TIME * (p.x < 0.5 ? 2.31 : -2.9);
			float cloth = smoothstep(0.0, 0.12, sin(phase * 2.0 + 7.3 * r) * r + bay.y * 0.76);
			vec3 load = mix(vec3(0.03, 0.12, 0.18), vec3(0.19, 0.68, 0.69), cloth);
			load += vec3(0.78,0.57,0.31)*smoothstep(0.74,1.01,sin(phase*3.0+12.1*r))*step(0.10,r);
			load *= 0.94-0.72*smoothstep(0.111,0.224,r);
			load += vec3(0.63,0.76,0.91)*smoothstep(0.79,0.97,dot(normalize(bay+vec2(0.0001)),vec2(-0.75,-0.64)))*smoothstep(0.11,0.21,r);
			finish = mix(finish, load, 1.0 - smoothstep(0.223, 0.238, r));
			room = mix(room * vec3(0.62, 1.07, 1.42), finish, body);
		}
	}
	vec2 pendant_at = vec2(fract(2.0 * (glass_uv.x - shift.x * 0.052)) - 0.5, glass_uv.y - 0.167);
	float shade = (1.0 - smoothstep(0.01, 0.04, length(pendant_at * vec2(0.47, 1.0)) - 0.055)) * step(pendant_at.y, 0.023);
	float pendant = 1.0 - smoothstep(0.011, 0.034, length((pendant_at - vec2(0.0, 0.031)) * vec2(0.29, 1.0)));
	float cable = (1.0 - smoothstep(0.004, 0.014, abs(pendant_at.x))) * (1.0 - step(0.0, pendant_at.y));
	room = mix(room, vec3(0.17, 0.09, 0.12), cable);
	room = mix(room, vec3(0.90, 0.42, 0.12), shade);
	room += vec3(1.0, 0.63, 0.21) * (pendant * 0.96 + 0.31 * exp(-length(pendant_at) * 6.1));
	float reflection = pow(max(0.0, 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)))), 2.0);
	float skyline = smoothstep(0.41, 0.46, glass_uv.y + shift.y * 0.15);
	vec3 glass = mix(vec3(0.12, 0.18, 0.23), vec3(0.38, 0.46, 0.53), (1.0 - glass_uv.y) * (1.0 - skyline * 0.34));
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-normalize(VIEW), normalize(NORMAL));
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
	room = mix(room,diffuser,etching*0.36);
	ALBEDO = mix(room, glass, mix_glass) * 0.32 * inset;
	EMISSION = mix(room * (night ? (open_at_night ? 0.98 : 0.42) : 0.89), glass * 0.79, mix_glass) * inset;
	ROUGHNESS = 0.19 + etching*0.37 + patina*0.25 - max(runoff, sill_water) * 0.08;
}
