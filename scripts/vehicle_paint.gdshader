shader_type spatial;
// Keep only the broad sky lobe and direct illumination on painted
// panels. The extra fractal channel exceeds Metal's complexity here.
#define FROSTED_COAT
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/vehicle_reflection.gdshaderinc"
#include "res://scripts/bodywork.gdshaderinc"

uniform vec4 paint_color : source_color;
uniform int finish = 0;
uniform bool touring = false;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D beaded_coat : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D clear_finish : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wheel_spray : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal_scale : filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2DArray tread_throw : repeat_disable,filter_linear_mipmap;
OBJECT_VALUE vec4 panel_state OBJECT_SLOT(6) = vec4(0.);
uniform sampler2D finish_map : repeat_enable,filter_linear_mipmap;
uniform sampler2D road_grit : repeat_enable,filter_linear_mipmap;
uniform sampler2D department : repeat_disable,filter_linear_mipmap;
uniform bool wet = false;
global uniform vec4 gas_front;
OBJECT_VALUE int sedan_livery OBJECT_SLOT(9) = 0;
OBJECT_VALUE bool wagon_body OBJECT_SLOT(10) = false;
varying vec3 panel;
varying vec3 panel_normal;

void vertex() {
	panel = VERTEX;
	panel_normal = NORMAL;
	VERTEX = crush(VERTEX,!wagon_body);
}

float random_at(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

// The municipal markings are applied in undamaged chassis space, then
// receive the same reflections, dents and exposed primer as the doors.
float stencil(vec2 q,vec2 size,vec4 crop,float pixel) {
	vec2 uv = q/size+.5;
	float density = max(crop.z/size.x,crop.w/size.y);
	float lod = max(0.,log2(max(.001,density*pixel*.65)));
	float inside = 1.-step(.5,max(abs(uv.x-.5),abs(uv.y-.5)));
	vec2 at = (crop.xy+clamp(uv,vec2(0.),vec2(1.))*crop.zw)/vec2(1536.,1024.);
	return inside*textureLod(department,at,min(lod,5.)).r;
}

void fragment() {
	vec3 view_dir = normalize(VIEW);
	float angle = max(0.0, 1.0 - abs(dot(normalize(NORMAL), view_dir)));
	vec2 registration = body_finish.xy;
	float patina = mix(0.42,1.29,body_finish.z);
	float mica = body_finish.w * (finish == 2 ? 0.22 : 1.0);
	float flake = random_at(floor(panel * mix(263.0,209.0,mica)) + body_finish.xyz);
	float detail = 1.0 - smoothstep(0.006, 0.018, max(length(dFdx(panel)), length(dFdy(panel))));
	float dust = (1.0 - smoothstep(0.39, 0.82, panel.y)) * (0.66 + 0.34 * sin(panel.x * 7.0 + panel.z * 11.0));
	float spray = dust * smoothstep(0.39, 0.73, random_at(floor(panel * vec3(31.0, 12.0, 31.0))));
	float flank = 1.0 - smoothstep(0.28, 0.78, abs(panel_normal.y));
	float along = max(abs(panel.x), abs(panel.z));
	float arch = 1.0 - smoothstep(0.15, 0.68, abs(along - 1.33));
	float tire_height = 1.0 - smoothstep(0.46, 0.92, panel.y);
	// Two scales of road salt, streaks and windblown grit along the sills.
	// Work in panel space so a moving car carries its own patina.
	vec2 side_uv = vec2(panel.x+panel.z*0.81, panel.y)+registration;
	vec2 top_uv = panel.xz+registration;
	vec2 st = mix(top_uv,side_uv,flank);
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Replace the unfiltered glitter at grazing angles with a filtered
	// flake distribution. Even the smallest flecks travel with the car.
	vec3 lacquer=texture(clear_finish,st*4.36).rgb-vec3(.50,.083,.499);
	flake=mix(.5,clamp(.33*flake+.335+lacquer.g*.97,.0,1.),detail);
	vec2 throw_uv=vec2(side_uv.x,side_uv.y+.24*side_uv.x);
	vec3 spray_map=texture(wheel_spray,throw_uv*1.73).rgb;
#endif
	float grain = texture(finish_map,st * 1.77).r;
	float stain = texture(finish_map,side_uv*vec2(0.27,0.14)).r;
	float streak = texture(finish_map,side_uv*vec2(1.6,0.105)+stain*0.031).r;
	float dust_line = 1.0-smoothstep(0.25,0.61,panel.y+0.20*(0.54-stain)+0.13*(0.5-streak));
	dust = mix(dust,dust_line,0.67)*(0.38+0.80*stain);
	float grit = smoothstep(0.55,0.89,grain)*tire_height*(0.31+0.44*arch)*flank;
	// Sweep dirt rearward from the wheel opening, keeping the spots in
	// panel space. The asphalt scan breaks up the edge at grazing angles.
	float lengthwise = wagon_body ? panel.z : panel.x;
	float rail = wagon_body ? abs(panel.x) : abs(panel.z);
	vec2 behind = vec2(lengthwise,panel.y);
	float spray_z = mod(lengthwise+1.33,2.66)-0.44;
	float thrown = smoothstep(-0.06,0.125,spray_z)*(1.0-smoothstep(0.19,0.67,spray_z));
	float soil = texture(road_grit,behind*vec2(0.8,1.35)+registration+vec2(0.03*stain,0.22)).r;
	float splash = smoothstep(0.47,0.80,grain+0.47*(soil-0.30))*thrown;
	splash *= smoothstep(0.68,0.9,rail)*tire_height*flank;
	// Fine road salt forms a broken tide mark at the lip of each wheel
	// opening. Dry streaks fan back from the tires and wash out in rain.
	vec3 chassis = chassis_point(panel,!wagon_body);
	vec2 axle = vec2(abs(chassis.z)-(wagon_body ? 1.29 : 1.33),chassis.y-(wagon_body ? 0.37 : 0.332));
	float arc = length(axle)-(wagon_body ? 0.418 : 0.375);
	float side_mask = smoothstep(0.70,0.93,abs(chassis.x));
	float well = (1.0-smoothstep(0.012,0.127,abs(arc+0.033*(grain-0.5))))*side_mask;
	vec2 wake = vec2(chassis.z,chassis.y-0.24*spray_z+0.035*stain);
	float salt = texture(finish_map,wake*vec2(0.36,2.72)+registration.yx).r;
	float flecks = smoothstep(0.43,0.79,salt*0.66+soil*0.38+0.45*(grain-0.32));
	float trail = thrown*flank*side_mask*(1.0-smoothstep(0.34,0.67,wake.y));
	float grime = clamp(patina*(0.56*well+0.43*trail)*(0.24+0.95*flecks),0.0,0.88);
	grit = clamp((grit+splash*0.96)*patina+grime*0.73,0.0,0.92);
	dust = clamp(dust*patina+grime*0.5,0.0,0.95);
	float film = 0.0;
	float runoff = 0.0;
	float water_load=max(panel_state.w,wet?sqrt(gas_front.y):0.);
	if (water_load>.001) {
		vec2 splatter_coords = vec2((panel.x + panel.z) * 44.0, panel.y * 35.0);
		vec2 cell = floor(splatter_coords);
		float spatter = random_at(vec3(cell, 19.0));
		vec2 splatter = fract(splatter_coords) - vec2(0.26 + spatter * 0.42, 0.52);
		float dot_mask = 1.0 - smoothstep(0.06, 0.27, length(splatter * vec2(1.0, 0.71)));
		film = flank * arch * tire_height * (0.19 + dot_mask * detail * smoothstep(0.33, 0.78, spatter) * 0.53);
		float column = (panel.x + panel.z * 0.83) * 31.0;
		float channel = random_at(vec3(floor(column), 6.0, 17.0));
		float drop_y = fract(panel.y * 4.0 + channel * 0.84+TIME*(.165+.47*channel)*step(.834,channel));
		runoff = (1.0 - smoothstep(0.08, 0.23, abs(fract(column) - 0.5))) * smoothstep(0.68, 0.89, channel)
			* smoothstep(0.31, 0.76, drop_y) * flank * detail * (1.0 - film)*water_load;
	}
	float water = water_load*(1.0 - dust * 0.78);
	vec2 drop_cell = panel.xz * 27.0;
	vec3 drop_id = vec3(floor(drop_cell), floor(panel.y * 6.0));
	float seed = random_at(drop_id);
	vec2 drop_center = vec2(seed, random_at(drop_id + vec3(13.0))) * 0.52 + 0.24;
	vec2 drop_at = fract(drop_cell) - drop_center;
	float bead = (1.0 - smoothstep(0.10, 0.20, length(drop_at))) * water * detail;
	float glint = (1.0 - smoothstep(0.015, 0.072, length(drop_at + vec2(0.055, 0.04)))) * bead;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Sample the rolled edges of water on the top and flanks with a
	// footprint in panel metres. Keep the long runoff marks on vertical trim.
	vec2 dew=vec2(.0);
	float drop_pixel=max(length(dFdx(panel)),length(dFdy(panel)));
	if(water_load>.001 && drop_pixel<.013){
		vec2 drop_uv=vec2(top_uv.x+.73*flank*panel.y,top_uv.y+.99*flank*panel.y);
		vec3 drops=textureLod(beaded_coat,drop_uv*4.88,max(.0,log2(max(.0001,drop_pixel)*5024.))).rgb;
		float beading=water*(1.-smoothstep(.002,.013,drop_pixel));
		dew=(drops.rg-.5)*beading;
		float flash=max(.0,-dew.x*.74+dew.y*.89);
		bead=clamp(.34*bead+1.47*beading*drops.b,.0,1.);
		glint=.26*glint+.63*flash*flash;
	}
#endif
	// Cool and warm pearl layers pick up different hues at grazing angles.
	vec3 interference = mix(vec3(1.14,1.036,0.87),vec3(0.87,1.055,1.18),body_finish.y);
	float flip = smoothstep(0.09,0.84,angle)*mica;
	vec3 enamel = paint_color.rgb * mix(vec3(1.0),interference,flip);
	// A deeper base and a tighter clear layer on the player's sedan.
	// Keep the respray colour, collision scuffs and wet-road film.
	if (touring) {
		enamel *= mix(vec3(.58,.56,.78),vec3(.91,1.,1.06),flip);
		mica = .84;
	}
	vec3 base = mix(enamel, art_color(vec3(0.34, 0.26, 0.18)), dust * (0.10 + 0.28*stain));
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	float side_spray=flank*tire_height*(.31+.69*arch)*detail;
	grit=clamp(grit*.69+side_spray*(.24*spray_map.r+.41*spray_map.g+.26*spray_map.b),.0,1.);
	base*=1.+detail*(.061*lacquer.r-.084*side_spray*spray_map.g);
#endif
	base *= 1.0 + (grain-0.5)*0.105 + (streak-0.54)*dust*0.31;
	vec3 sediment = mix(art_color(vec3(0.35,0.29,0.23)),art_color(vec3(0.58,0.53,0.46)),stain);
	base = mix(base,sediment,grit*(0.65-0.26*water_load));
	if (wagon_body) {
		// Narrow contrasting coach line, dark belt and hood pressings.
		float side = smoothstep(0.78,0.968,rail);
		float pixel = clamp(fwidth(panel.y),0.001,0.015);
		float belt = abs(panel.y-0.614-0.008*lengthwise);
		float inset = (1.0-smoothstep(0.062,0.067+pixel,belt))*side;
		float pin = (1.0-smoothstep(0.003,0.006+pixel,abs(belt-0.069)))*side;
		// Lacquered veneer in the belt moulding. Grain follows the rail,
		// bending slightly around a knot. The bright edge is brass or nickel.
		vec2 board = vec2(lengthwise,panel.y)+registration;
		vec2 knot = (board-vec2(0.57,0.99))*vec2(0.67,1.0);
		float deflect = 0.026*exp(-110.0*dot(knot,knot))+0.014*(stain-0.5);
		float fiber = texture(finish_map,vec2(board.x*0.12,(board.y+deflect)*3.77)).r;
		vec3 inlay = mix(art_color(vec3(0.17,0.093,0.064)),art_color(vec3(0.49,0.212,0.084)),body_finish.y);
		inlay *= 0.70+fiber*0.60;
		vec3 rim_ink = mix(art_color(vec3(0.96,0.77,0.43)),art_color(vec3(0.80,0.86,0.88)),body_finish.x);
		base = mix(base,inlay,inset*0.87);
		base = mix(base,rim_ink,pin);
		float hood = (1.0-smoothstep(-1.00,-0.94,lengthwise))*smoothstep(-2.05,-2.0,lengthwise)*smoothstep(0.79,0.87,panel.y);
		float shut = abs(rail-0.697-0.063*(lengthwise+2.0));
		base *= 1.0-0.8*hood*(1.0-smoothstep(0.003,0.008+fwidth(rail),shut));
	}
	float reflective = 0.;
	if(sedan_livery==3){
		vec3 p = chassis;
		bool tall = chassis_ratio>1.07;
		bool sport = chassis_ratio<.95;
		float height=tall?.775:(sport?.463:.545);
		float side=smoothstep(.66,.86,abs(p.x));
		float z=abs(p.z/chassis_ratio);
		float door=side*(1.-smoothstep(.88,.90,z));
		float dy = p.y-height-.124*smoothstep(.62,1.63,p.z);
		float stripe = abs(dy);
		float pixel = max(length(dFdx(p)),length(dFdy(p)));
		float feather = clamp(pixel*.6,.001,.032);
		float pin = 1.-smoothstep(.008,.012+feather,abs(stripe-.134));
		float thread = 1.-smoothstep(.002,.004+feather,abs(stripe-.16));
		float blue = 1.-smoothstep(.124,.13+feather,stripe);
		float body = smoothstep(.43,.51,z)*(1.-door);
		vec3 gold = art_color(vec3(1.,.756,.216));
		vec3 paper = art_color(vec3(.963,.977,1.));
		vec3 navy = art_color(vec3(.047,.092,.172));
		base=mix(base,navy,max(body*.977,blue*side));
		base=mix(base,gold,(pin+.53*thread)*side);
		float squad = tall?1.:(sport?2.:0.);
		float label = 0.;
		float badge = 0.;
		float motto = 0.;
		if (side>.0) {
			// Read left-to-right on both doors. Keep away from the handle
			// and forward wheel opening on the shorter pursuit coupe.
			float face = -sign(p.x);
			if (p.z < (sport?.333:.126)) {
				float middle = sport?-.161:(tall?-.41:-.367);
				vec2 at = vec2((p.z-middle)*face,height-p.y);
				if (at.y < .125) {
					label = stencil(at,vec2(tall?1.01:.91,.213),vec4(0.,0.,1536.,303.),pixel);
				} else {
					motto = stencil(at-vec2(0.,.192),vec2(.69,.065),vec4(626.,752.,910.,122.),pixel);
				}
			} else if (p.z < .84) {
				float mid = sport?.547:.478;
				badge = stencil(vec2((p.z-mid)*face,height-p.y),vec2(sport?.297:.379),vec4(19.,338.,538.,538.),pixel);
			} else if(p.z>1.52*chassis_ratio) {
				label = stencil(vec2((p.z-1.938*chassis_ratio)*face,-dy),vec2(.223,.162),vec4(645.+286.*squad,324.,272.,210.),pixel);
			}
			badge *= side;
			label *= side;
			motto *= side;
		} else if (p.y>(tall?1.691:(sport?1.15:1.344)) && panel_normal.y>.66) {
			// Unit number aft of the light bar, legible from bridges and the
			// elevated camera. The coupe has the shortest strip of roof.
			float center = tall?.881:(sport?.323:.388);
			vec2 size = tall?vec2(.865,.63):(sport?vec2(.312,.183):vec2(.414,.292));
			vec2 top = vec2(p.x,p.z-center);
			float field = 1.-smoothstep(.52,.53+feather,max(abs(top.x/size.x),abs(top.y/size.y)));
			base = mix(base,navy,field);
			label = stencil(top,size,vec4(645.+286.*squad,324.,272.,210.),pixel);
		} else if (p.z>1.8*chassis_ratio && !tall && panel_normal.y>.54) {
			// Stencil on the short deck, forward of the spoiler supports.
			vec2 at = vec2(p.x,p.z-(sport?1.61:1.917));
			label = stencil(at,vec2(.714,sport?.115:.143),vec4(0.,0.,1536.,303.),pixel);
		} else if (tall && p.z>2.36 && p.y<.702) {
			label = stencil(vec2(p.x,.643-p.y),vec2(.591,.092),vec4(0.,0.,1536.,303.),pixel);
		} else if (p.z < -1.14*chassis_ratio && panel_normal.y>.5) {
			vec2 hood = vec2(-p.x,-p.z/chassis_ratio-1.63);
			if (hood.y<.113) {
				badge = stencil(hood+vec2(0.,.079),vec2(.381),vec4(19.,338.,538.,538.),pixel);
			} else {
				label = stencil(hood-vec2(0.,.191),vec2(.61,.119),vec4(627.,551.,900.,154.),pixel);
			}
		}
		base=mix(base,navy,motto);
		base=mix(base,paper,label);
		base=mix(base,gold,badge);
		reflective = max(max(label,badge),pin*.44*side);
	}else if (sedan_livery == 1) {
		// The imported sedan runs along local X. The pair crosses the hood and trunk.
		float edge = abs(abs(panel.z) - 0.16);
		float feather = clamp(fwidth(panel.z), 0.001, 0.026);
		float stripe = 1.0 - smoothstep(0.045, 0.047 + feather, edge);
		float deck = smoothstep(0.34, 0.71, panel_normal.y);
		float dark_body = 1.0 - smoothstep(0.09, 0.25, dot(paint_color.rgb, vec3(0.21, 0.72, 0.07)));
		vec3 stripe_ink = mix(vec3(0.035, 0.059, 0.075), vec3(0.48, 0.54, 0.51), dark_body);
		base = mix(base, stripe_ink * (1.095 + (flake-0.5)*detail*0.19), stripe * deck * 0.92);
	} else if (sedan_livery == 2) {
		float sedan_flank = smoothstep(0.31, 0.76, abs(panel_normal.z));
		float belt_height = 0.68 + panel.x * 0.019;
		float lower = (1.0 - smoothstep(belt_height - 0.03, belt_height, panel.y)) * sedan_flank;
		float belt = (1.0 - smoothstep(0.008, 0.022 + fwidth(panel.y), abs(panel.y - belt_height))) * sedan_flank;
		base = mix(base, base * vec3(0.39, 0.45, 0.52), lower * 0.90);
		base = mix(base, vec3(0.46, 0.35, 0.21), belt * 0.64);
	}
	base = mix(base * (1.0 - water * 0.08), art_color(vec3(0.23, 0.18, 0.13)), water_load * clamp(spray * detail * 0.24 + film, 0.0, 0.72));
	base *= 1.0 - runoff * 0.14;
	ALBEDO = base * (0.96 + angle * 0.07 + (flake - 0.5) * detail * 0.025 - bead * 0.08) + glint * vec3(0.21, 0.25, 0.29);
	// Gently crown the long panels so highlights move across even a flat deck.
	vec3 normal_ws = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec3 crown = mat3(MODEL_MATRIX) * vec3(panel.x * (wagon_body ? 0.24 : 0.077), (panel.y - 0.647) * mix(.72,.19,flank*smoothstep(.74,.88,rail)), panel.z * (wagon_body ? 0.077 : 0.24));
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 drop_slope=mat3(MODEL_MATRIX)*vec3(dew.x,flank*(dew.x*.73-dew.y),-dew.y);
	crown+=.169*(drop_slope-normal_ws*dot(drop_slope,normal_ws));
#endif
	// A rolled shoulder and recessed rocker catch a narrow moving highlight.
	float belt = panel.y-0.805-lengthwise*0.016;
	float fold = 0.048*exp(-abs(belt)*41.0)-0.029*exp(-abs(belt+0.043)*49.0);
	fold += 0.081*exp(-abs(panel.y-0.368)*47.0);
	crown += mat3(MODEL_MATRIX)[1]*fold*flank*smoothstep(0.71,0.84,rail);
	float scrape = 0.0;
	float scuff = 0.0;
	if (crush_a.w > 0.0) {
		vec3 p = chassis_point(panel,!wagon_body);
		vec4 strike = nearest_hit(p);
		vec3 offset = p-strike.xyz;
		float end = step(1.95*chassis_ratio,abs(strike.z));
		float across = mix(offset.z,offset.x,end);
		float d = length(offset*vec3(1.0,1.53,mix(0.74,1.0,end)));
		float zone = (1.0-smoothstep(0.03,0.38+0.83*strike.w,d))*sqrt(strike.w);
		// Keep the paint on displaced panels. Most flaking occurs in the
		// narrow contact patch, tapering off toward the end of each score.
		float bend_wave=across*7.8+offset.y*11.34+offset.z*4.1;
		float ridge=cos(bend_wave+.46*sin(offset.y*7.-across*4.));
		vec3 wrinkled=vec3(-offset.x+ridge*.046,-1.4*offset.y+ridge*.109,-offset.z-ridge*.051);
		vec3 bend=wagon_body?wrinkled:vec3(wrinkled.z,wrinkled.y,-wrinkled.x);
		normal_ws=normalize(normal_ws+mat3(MODEL_MATRIX)*bend*zone*.95);
		float rub=offset.y+.041*across+.014*sin(5.*across)+.009*(grain-.5);
		float score=texture(finish_map,vec2(.74*across,3.8*rub)).r;
		float flakes=texture(road_grit,vec2(across*1.41,rub*3.6)).r;
		float shape=rub+.029*sin(across*4.1)+.063*across*across;
		float swath=1.-smoothstep(.014,.044+.112*strike.w,abs(shape));
		float abrade=zone*(.313+.728*swath)+(score-.49)*.482+(grain-.523)*.237;
		float shear=(rub+.012*sin(across*5.3)+.005*(stain-.5))*42.;
		float bands=abs(fract(shear)-.5);
		float width=clamp(fwidth(shear),.023,.421);
		float track=(1.-smoothstep(.031,.099+width,bands))*(1.-smoothstep(.126,.414,width));
		track*=.31+.69*random_at(vec3(floor(shear),18.,2.));
		float scratch=swath*track*smoothstep(.106,.45,zone+.24*(score-.43))*smoothstep(.015,.118,zone);
		float bare_edge=smoothstep(.581,.886,abrade)*smoothstep(.389,.784,zone);
		scuff=max(.84*scratch,.77*bare_edge);
		scrape=max(scratch*.721,bare_edge*smoothstep(.562,.841,score+.52*(flakes-.45)+.13*zone));
		vec3 bare=mix(art_color(vec3(.29,.293,.32)),art_color(vec3(.764,.758,.707)),smoothstep(.354,.718,grain+scratch*.21));
		ALBEDO=mix(ALBEDO,art_color(vec3(.166,.161,.153)),.74*scuff);
		ALBEDO=mix(ALBEDO,bare,scrape);
		// Normals of the folded triangles now break up reflections.
		vec3 metal = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		metal *= sign(dot(metal,NORMAL));
		normal_ws = normalize(mix(normal_ws,mat3(INV_VIEW_MATRIX)*metal,zone*0.57));
	}
	// The touring body has a raised sill and a pressed number-plate
	// recess. Let their real curvature drive the moving highlights.
	float crown_weight=1.0-abs(normal_ws.y)*.26;
	if(touring)crown_weight*=mix(.68,.37,smoothstep(1.882,2.333,abs(panel.x)));
	vec3 coat = normalize(normal_ws + crown * crown_weight);
	// Ripples in clear lacquer perturb the reflection without bending the silhouette.
	vec2 peel = vec2(grain-0.5,texture(finish_map,st.yx*1.97+0.5).r-0.5);
	coat = normalize(coat+mat3(MODEL_MATRIX)*vec3(peel.x,peel.y,-peel.x)*(0.012+water*0.02));
	// Supply the curved lacquer normal to the lighting and SSR passes.
	// Taper it near the contour to keep the reflection above the surface.
	float coating = (1.0 - 0.64 * angle) * (1.0 - 0.58 * dust);
	NORMAL = normalize(mat3(VIEW_MATRIX) * mix(normal_ws,coat,coating * 0.56));
	vec3 ray = reflect(mat3(INV_VIEW_MATRIX) * -view_dir, coat);
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 city = avenue(ray,world,(touring ? 0.024 : 0.029) + 0.021*(1.0-mica) + 0.049*dust);
	float fresnel = pow(angle,2.55);
	float shoulder = smoothstep(0.02,0.48,normal_ws.y);
	float rim = smoothstep(0.04,0.18,normal_ws.y) * (1.0-smoothstep(0.32,0.72,normal_ws.y));
	float flank_light = smoothstep(0.68,0.86,panel.y) * (1.0 - smoothstep(0.88,0.985,panel.y));
	float lower_light = smoothstep(0.23,0.39,panel.y) * (1.0 - smoothstep(0.38,0.62,panel.y));
	float pearl = 0.46 + 0.49 * shoulder + 0.27 * flank_light + 0.15 * lower_light;
	vec3 pigment = ALBEDO;
	// Roll the base coat into shadow along the lower door and under
	// the nose. Clearcoat still sees the street even on a dark panel.
	float lower_return = smoothstep(.26,.86,panel.y);
	ALBEDO *= pearl*mix(.61,.92,lower_return);
	float gloss = (finish == 2 ? 0.67 : 1.0) * (1.0 - film*0.63);
	float daylight=clamp(gas_sun.w,0.,1.);
	float sun = mix(.26,1.,daylight);
	EMISSION = (pigment * (.073 + .124*flank_light + .049*lower_light) +
		rim * art_color(vec3(0.34,0.38,0.45)) * (0.39 + 0.61*max(0.0,coat.x))) * sun;
	// At normal incidence most of the light passes through the clear
	// varnish into the coloured coat. Keep neutral reflections grazing
	// the edges and when looking along a wet street.
	if(touring){
		float slope=clamp(.69*fresnel+.47*water+.74*(1.-daylight),.0,1.);
		vec3 undercoat=mix(vec3(.39)+.61*sqrt(max(pigment,vec3(.0))),vec3(1.),slope);
		city*=undercoat;
	}
	EMISSION += city * ((touring ? mix(.18,.126,daylight) : .134) + .497*fresnel + water*.094 + shoulder*.018) * gloss;
	// Each fleck is fixed in the lacquer. Its reflection changes with view.
	float alignment = clamp(1.0-abs(flake-(0.82+0.14*ray.y)),0.0,1.0);
	float sparkle = 1.0-smoothstep(0.003,0.009,max(length(dFdx(panel)),length(dFdy(panel))));
	float flake_mask = smoothstep(0.897,0.99,alignment)*sparkle*(0.34+1.30*mica);
	EMISSION += city*interference*flip*0.081;
	float pin = pow(max(0.0,dot(gas_sun.xyz,ray)),6.0) + 0.08*shoulder;
	EMISSION += (sun_tint.rgb+pigment)*flake_mask*(.006+pin*.077)*(1.0-dust*0.83)*sun_strength;
	EMISSION += pigment*reflective*(.22+.28*(1.-angle));
	EMISSION *= (1.0 - dust*0.27 - grit*0.18)*(1.0-scuff*0.87);
	float metallic = finish == 1 ? 0.64 : (finish == 2 ? 0.16 : 0.37);
	float finish_roughness = finish == 1 ? 0.22 : (finish == 2 ? 0.48 : 0.29);
	METALLIC = (metallic+0.17*(mica-0.36))*(1.0-0.56*dust)*(1.-.75*reflective);
	finish_roughness += 0.083*(0.5-mica);
	ROUGHNESS = clamp(mix(finish_roughness, 0.17, water * 0.66) + dust * 0.28 + (grain-0.5)*0.10
		+ (flake - 0.5) * detail * 0.08 + film * 0.22 - runoff * 0.043 + grit*0.13,0.09,0.96);
	CLEARCOAT = mix((finish == 2 ? 0.29 : 0.74) - dust * 0.24, 0.88, water * 0.62) * (1.0 - film * 0.55);
	CLEARCOAT_ROUGHNESS = mix(.166 + dust * 0.29, .103, water) - bead * 0.06;
	if (touring) {
		float deck=smoothstep(.3,.95,normal_ws.y);
		CLEARCOAT = .82-.19*dust+.11*water;
		CLEARCOAT_ROUGHNESS = .136+.151*dust-.027*water;
		ROUGHNESS = max(.156,ROUGHNESS-.049);
		METALLIC = mix(METALLIC,.65,.76*(1.-grit));
		ALBEDO*=1.-.16*deck*daylight;
	}
	ROUGHNESS = mix(ROUGHNESS,0.78-0.36*scrape,scuff);
	METALLIC = mix(METALLIC,0.09+0.73*scrape,scuff);
	CLEARCOAT = clamp(CLEARCOAT+0.19*(mica-0.4),0.0,1.0)*(1.0-scuff)*(1.0-0.37*grit);
	// Baked against the closed metal parts in the Blender workshop.
	// The alpha channel on these opaque panels stores light access,
	// including the lips around the glazing and recessed hardware.
	float shield=1.-clamp(COLOR.a,.17,1.);
	AO=1.-.83*shield;
	ALBEDO*=1.-.365*shield;
	EMISSION*=1.-.81*shield;
	ROUGHNESS=clamp(ROUGHNESS+.087*shield,.08,.96);
	CLEARCOAT*=1.-.54*shield;
	// Light falls off under the sill. The belt above it still reflects
	// the street, with a broader lobe on panels coated in spray.
	float return_lip=1.-smoothstep(.16,.53,panel.y);
	float mist_band=return_lip*water*clamp(.84+.31*grain,0.,1.);
	ALBEDO*=1.-.23*return_lip;
	EMISSION*=1.-.41*return_lip-.14*mist_band;
	CLEARCOAT_ROUGHNESS+=.126*mist_band;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	float finish_weight=detail*(1.-scuff)*(1.-.69*water);
	ROUGHNESS=clamp(ROUGHNESS+finish_weight*(.078*lacquer.b-.049*lacquer.g),.09,.96);
	CLEARCOAT_ROUGHNESS=clamp(CLEARCOAT_ROUGHNESS+finish_weight*(.114*lacquer.r+.069*lacquer.b),.077,.64);
#endif
	// Sun-bleached primer, creeping corrosion and an unmatched salvage
	// panel. Stains travel with the metal and remain after crash repair.
	if (finish>=5) {
		float edge=1.-smoothstep(.008,.058,abs(panel.y-.506));
		float chips=texture(road_grit,st*.76+registration).g;
		float patchiness=texture(finish_map,st*.48+vec2(.03,.74)).g;
		float scale_mask=stain*.22+grain*.26+streak*.12+chips*.41+patchiness*.32;
		#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 corrosion=texture(metal_scale,st*1.53).rgb;
		scale_mask+=detail*(.19*(corrosion.r-.22)+.156*(corrosion.g-.5)+.123*(corrosion.b-.098));
#endif
		float bloom=smoothstep(.63,.84,scale_mask+.157*dust+.15*arch*tire_height+.16*edge);
		float patch=finish==5 ? step(panel.x,-1.48)*smoothstep(.53,.80,panel.y) : step(.68,panel.x)*step(.72,panel.z);
		vec3 oxide=art_color(mix(vec3(.26,.094,.052),vec3(.79,.391,.12),clamp(grain*1.5-.19,0.,1.)));
		vec3 primer=art_color(vec3(.38,.405,.43))*(.69+.5*grain);
		ALBEDO=mix(ALBEDO,primer,patch*.90);
		ALBEDO=mix(ALBEDO,oxide,bloom*.94);
		EMISSION*=.36*(1.-bloom);
		CLEARCOAT*=.16;
		METALLIC*=.41;
		ROUGHNESS=mix(ROUGHNESS,.88-water*.26,.82);
	} else if(finish>=3){
		// Woven carbon on the rocker panels and engine cover.
		float cowl=smoothstep(1.47,1.56,panel.x/chassis_ratio)*smoothstep(.77,.92,panel.y)*(1.-smoothstep(.39,.41,abs(panel.z)));
		float carbon=max(1.-smoothstep(.30,.35,panel.y),cowl);
		vec2 weave=(st+vec2(st.y,-st.x))*118.;
		float tow=sin(weave.x)*sin(weave.y)*detail;
		ALBEDO=mix(ALBEDO,art_color(vec3(.127+.054*tow)),carbon);
		EMISSION*=1.-.48*carbon;
		CLEARCOAT=.91;
		ROUGHNESS=mix(.182,.264+.05*tow,carbon);
		// Carry the panel reveal around the lower return of the single door.
		float side=smoothstep(.76,.83,abs(panel.z));
		float lower=1.0-smoothstep(.32,.52,panel.y);
		float edge=panel.x-.563*chassis_ratio+.061*lower*lower;
		float span=smoothstep(.265,.305,panel.y)*(1.-smoothstep(.847,.891,panel.y));
		float aa=min(.015,fwidth(edge)*.54);
		float gap=(1.-smoothstep(.002,.0045+aa,abs(edge)))*span*side;
		ALBEDO*=1.-.89*gap;
		EMISSION*=1.-.96*gap;
		ROUGHNESS+=.32*gap;
	}
	// Axle-relative spray. Project the tail onto a second strip of the
	// same field, so that the bumper catches a broad fan behind each tire.
	float along_sill=chassis.z/chassis_ratio;
	float tail=smoothstep(1.84,2.15,abs(along_sill))*(1.-smoothstep(.7,.93,abs(chassis.x)));
	float track=mix(along_sill,1.92+(.68-abs(chassis.x))*.64,tail);
	float side_id=step(.0,chassis.x);
	float sheet=mod(floor(body_finish.x*4.)+side_id+floor(body_finish.y*2.)*2.,4.);
	vec2 deposit_uv=vec2(.5+track/5.12,chassis.y/1.28);
	vec2 dx=dFdx(deposit_uv),dy=dFdy(deposit_uv);
	if(panel_state.z>.0 && chassis.y<1.28){
		vec4 silt=textureGrad(tread_throw,vec3(deposit_uv,sheet),dx,dy);
		float hit=clamp(.57*silt.r+.86*silt.g+.74*silt.b,.0,1.);
		float low=1.-smoothstep(.29,.94,chassis.y);
		float wall=.17+.83*flank;
		float mask=wall*mix(side_mask,along_sill>.0?.81:.37,tail);
		float buildup=panel_state.z*mask*clamp(hit+.128*low+.146*silt.a,.0,.96);
		vec3 clay=art_color(mix(vec3(.39,.325,.262),vec3(.692,.627,.53),
			clamp(.95*grain+.17*silt.a+.25*stain,.0,1.)));
		clay*=1.-.56*water_load;
		ALBEDO=mix(ALBEDO,clay*(1.-.47*shield),buildup);
		ROUGHNESS=mix(ROUGHNESS,.855-.49*water_load,buildup);
		EMISSION*=1.-buildup*(.96-.27*water_load);
		METALLIC*=1.-buildup;
		CLEARCOAT*=1.-buildup*(.98-.63*water_load);
	}
}
