shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define PACKED_BUILDING
#endif
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"

#include "res://scripts/interior.gdshaderinc"
#include "res://scripts/after_hours.gdshaderinc"
#include "res://scripts/night_floors.gdshaderinc"
#include "res://scripts/evening_rooms.gdshaderinc"
#include "res://scripts/facade_lighting.gdshaderinc"
varying flat float floor_offset;
varying flat float installed;

uniform vec4 haze : source_color = vec4(0.52, 0.56, 0.62, 1.0);
uniform vec4 horizon : source_color = vec4(0.89, 0.73, 0.62, 1.0);
uniform bool night;
uniform bool wet;
#include "res://scripts/facade_scan.gdshaderinc"
#include "res://scripts/stone_finish.gdshaderinc"
#include "res://scripts/glass_finish.gdshaderinc"
#include "res://scripts/skyline_profiles.gdshaderinc"
uniform vec4 cladding_colors[16];
uniform vec4 glazing_colors[16];
uniform vec4 trim_colors[16];
varying flat vec3 cladding;
varying flat vec3 coating;
varying flat vec3 reveal_color;
varying vec3 world;
varying vec3 face;
varying vec3 local;
varying flat vec3 mass;
varying flat vec4 skin;
varying flat vec2 origin;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	face = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	origin = MODEL_MATRIX[3].xz;
	skin = INSTANCE_CUSTOM;
	floor_offset = round((1.-COLOR.a)*64.);
	installed = round((1.-COLOR.r)*8.)-1.;
	int finish_id = clamp(int(round(skin.a*15.0)),0,15);
	cladding = cladding_colors[finish_id].rgb;
	coating = glazing_colors[finish_id].rgb;
	reveal_color = trim_colors[finish_id].rgb;
	mass = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	local = VERTEX * mass;
}

float line(float p, float width, float aa) {
	// Filter the two sides independently. A thin rail viewed at a
	// distance contributes only the fraction of a pixel that it covers.
	float spread=max(.00001,.79*aa);
	float d=abs(p);
	return smoothstep(-spread,spread,width-d)-smoothstep(-spread,spread,-width-d);
}

// Balanced mode projects one opposite wall. It samples the neighboring
// lot directly and skips the ray traversal and secondary building hits.
// A distant sky remains visible through gaps and above the parapet.
vec3 opposite_wall(vec3 point, vec3 ray, vec3 wall_normal, float blur){
	if(textureSize(gas_grid,0).y<480 || blur>.20){return vec3(.0);}
	float angle=dot(wall_normal,ray);
	if(angle<=.16){return vec3(.0);}
	vec3 step_ray=ray/angle;
	vec2 center=floor(point.xz/23.)*23.+11.5+wall_normal.xz*23.;
	float distance_m=dot(center-point.xz,wall_normal.xz)-5.4;
	vec3 image=point+step_ray*distance_m;
	ivec2 slot=ivec2(floor(image.xz/23.))+ivec2(48);
	if(any(lessThan(slot,ivec2(0))) || any(greaterThanEqual(slot,ivec2(96)))){return vec3(.0);}
	vec4 floors=texelFetch(gas_grid,slot+ivec2(0,384),0);
	if(floors.z<.5){return opposite_windows(point,ray,wall_normal,blur)*.42*city_supply(image);}
	bool raised=floors.y>.1 && image.y>floors.x+floors.y;
	vec4 bounds=texelFetch(gas_grid,slot+ivec2(0,raised?288:0),0);
	vec2 address=(bounds.xy+bounds.zw)*.5;
	vec2 size=bounds.zw-bounds.xy;
	bool side=abs(wall_normal.x)>.5;
	float depth=side?size.x:size.y;
	float width=side?size.y:size.x;
	image=point+step_ray*(dot(address-point.xz,wall_normal.xz)-depth*.5);
	vec2 uv=vec2(side?image.z-bounds.y:image.x-bounds.x,image.y-floors.x);
	float pattern=office_key(address,0.,91.);
	bool office=floors.z>2.5;
	float pitch=office?office_module(address):(floors.z>1.5?mix(2.11,2.78,pattern):mix(2.61,3.39,pattern));
	float bays=max(2.,round(width/pitch));
	vec2 grid=vec2(uv.x*bays/width,uv.y/3.08);
	float edge=min(min(grid.x,bays-grid.x),min(grid.y,floors.w-grid.y));
	if(edge<=.0){return vec3(.0);}
	float spread=.038+blur;
	float key=room_lottery(floor(grid)+floor(address*.71)-wall_normal.xz*7.);
	float clear=1.-smoothstep(.035,.2,blur);
	vec3 light=office?reflected_office(grid,bays,address,-wall_normal.xz,vec3(.0),key,spread,clear,1.):
		reflected_flat(grid,-wall_normal.xz,pattern,vec3(.0),key,spread,clear,1.);
	vec2 pane=abs(fract(grid)-.5);
	float width_uv=office?.402:.29;
	float glass=1.-smoothstep(width_uv-spread,width_uv+spread,max(pane.x,pane.y));
	return art_color(light)*(.436*clear*glass*smoothstep(.16,.48,angle)*city_supply(image));
}

// Where a pixel overlaps a second window, evaluate the switch and
// average transmission of that room. The full furniture pass runs only
// once. These addresses must match the ones in the near window below.
vec3 adjacent_light(vec2 index,float bays,float style,bool office,vec3 sky,float grazing) {
	float suite=room_lottery(index+floor(origin*.71)+round(face.xz)*7.);
	vec3 tint;
	float power;
	if(office){
		float row=max(0.,index.y+floor_offset);
		float key=office_key(origin,row,1.);
		vec3 span=office_span(index,bays,key,origin,row,face.xz);
		vec4 lamp=office_lamp(span,key,office_key(origin,0.,0.),suite);
		power=lamp.a;
		tint=art_color(lamp.rgb);
	}else{
		float seed=room_lottery(vec2(index.y+floor_offset,style*39.)+round(face.xz)*3.7);
		power=suite_power(index.x,suite,seed,style,false);
		tint=mix(vec3(1.),art_color(suite_lamps(suite,seed,style,false)),.69);
	}
	// Approximate the room average in display space on GL and linear
	// space on Metal. Both include a little ambient through unlit glass.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 through=vec3(.053)+tint*power*(office?.381:.378);
#else
	vec3 through=vec3(.011)+tint*power*(office?.312:.334);
#endif
	return (through*(1.-.59*grazing)+sky*(.286+.56*grazing)*(1.-power*.43));
}

void fragment() {
	float range_m = distance(world,CAMERA_POSITION_WORLD);
	float close_up = 1.0 - smoothstep(98.0,268.0,range_m);
	float structure = 1.0 - smoothstep(390.0,987.0,range_m);
	bool warehouse = skin.r < 0.25;
	bool office = skin.r > 0.75;
	bool side = abs(face.x) > 0.5;
	float along = side ? local.z : local.x;
	float width = side ? mass.z : mass.x;
	// Keep the same arrangement of bays and trim through a stepped tower,
	// even when the upper plate has a different centre and width.
	float style = office_key(origin,0.,91.);
	float design = fract(13.7*skin.g+7.15*skin.b);
	float pattern_id = floor(fract(skin.b*17.32+skin.g*6.13)*8.0);
	float ribbon = step(0.67,design);
	float pier = 1.0-step(0.27,design);
	// Whole bays from corner to corner. Full floors line up with physical
	// balcony slabs and the projecting entrance canopy on each parcel.
	float pitch = warehouse ? mix(2.61,3.39,style) : (office ? office_module(origin) : mix(2.11,2.78,style));
	float bays = max(2.0,round(width/pitch));
	vec2 grid = vec2((along/width+0.5)*bays, (local.y+mass.y*0.5-0.10)/3.08);
	vec2 cell = fract(grid);
	vec2 pane = abs(cell-0.5);
	vec2 aa=clamp(fwidth(grid),vec2(.003),vec2(.51));
	vec2 aperture = warehouse ? vec2(0.359,0.247) : (office ? vec2(0.443,0.413) : vec2(0.296,0.294));
	// Narrow sash windows on stucco apartments, continuous curtain
	// walls or deep piers on offices, clerestories on older warehouses.
	if (office) {
		aperture -= vec2(0.083,0.089)*step(style,0.36);
	} else if (warehouse) {
		aperture.y += 0.089*(skin.b-0.5);
	} else {
		aperture += vec2(0.068,-0.044)*(style*2.0-1.0);
	}
	if (office) {
		aperture = mix(aperture,vec2(0.486,0.32),ribbon);
		aperture = mix(aperture,vec2(0.319,0.465),pier);
	} else if (warehouse) {
		aperture = mix(aperture,vec2(0.464,0.286),ribbon);
		aperture = mix(aperture,vec2(0.293,0.355),pier);
		// Brick arch courses above the taller mill windows.
		float curve = min(1.0,pane.x/aperture.x);
		aperture.y -= pier*step(0.5,cell.y)*0.128*curve*curve;
	}
	// Tall paired window bays on the older buildings. On glass towers
	// alternate curtain walls, ribbon windows, fins and diagonal bracing.
	if (office && pattern_id<2.0) {
		aperture=vec2(0.478,0.445);
	} else if (pattern_id>5.5 && !warehouse) {
		aperture.x=mix(aperture.x,0.426,0.6);
		aperture.y=0.384;
	}
	float wall = 1.0-abs(face.y);
	// Integrate the edges before applying the bright pane and its
	// jamb. Preserve the occupancy stripes along a foreshortened wall.
	vec2 filter_size=aa*(1.06+.28*smoothstep(vec2(.027),vec2(.168),aa));
	vec2 cover=vec2(line(pane.x,aperture.x,filter_size.x),line(pane.y,aperture.y,filter_size.y));
	float glazing=cover.x*cover.y*wall;
	float suite = room_lottery(floor(grid) + floor(origin*0.71)+round(face.xz)*7.0);
	float floor_seed = room_lottery(vec2(floor(grid.y)+floor_offset,style*39.0)+round(face.xz)*3.7);
	float warm = step(office ? 0.71 : 0.39,suite);
	float on = step(office ? 0.68 : 0.51, mix(suite,floor_seed,office?0.55:0.11));
	float upper = smoothstep(0.0,42.0,world.y);
	vec3 stone = art_color(cladding);
	float bronze = smoothstep(0.08,0.42,coating.r-coating.b);
	stone *= (0.89+0.16*upper+0.08*style) * (wet ? 0.86 : 1.0);
	vec3 tint_light = mix(vec3(0.7,0.85,0.98),vec3(1.0,0.74,0.43),warm);
	float darkness=night?1.:gas_twilight;
	float shift=tenant_light(darkness,floor_seed,style);
	float exterior=smoothstep(.42+.23*style,.96,darkness);
	float powered=on*(office?.65:.32);
	float blind = smoothstep(0.31,0.82,suite)*smoothstep(.62-aa.y,.62+aa.y,cell.y);
	// The reflection follows the eye and the sky even outside the traced
	// area. A slight deviation per pane breaks up reflected verticals.
	vec3 ray = normalize(world-CAMERA_POSITION_WORLD);
	// Thin glass bows between its spacers. Reflections shift by panel
	// even on the sky fallback and independently from window interiors.
	vec2 bow = (cell-.5)*(.0036+.0052*suite) + vec2(suite-.5,floor_seed-.5)*.0081;
	vec3 bow_world = side ? vec3(0.,bow.y,bow.x) : vec3(bow,0.);
	vec3 film=vec3(.0);
	if(range_m<103. && glazing>.01){
		vec2 margin=max(aperture-pane,vec2(.0))*vec2(width/bays,3.08);
		film=glass_condition(vec2(along,world.y)+origin,margin,wet?1.:.0,range_m);
		bow_world.y+=film.x*.72;
	}
	vec3 bounce = reflect(ray, normalize(face + bow_world*wall*structure));
	float elevation=clamp(bounce.y+.046*(suite-.5),0.0,1.0);
	vec3 reflected=mix(horizon.rgb,haze.rgb,smoothstep(.03,.84,elevation));
	reflected+=reflected_strike(bounce,.077);
	reflected*=.73+upper*.27;
	float sun_glint=pow(max(0.0,dot(bounce,gas_sun.xyz)),175.0);
	float window_facing=dot(face,gas_sun.xyz);
	vec3 room = art_color(mix(vec3(0.069,0.11,0.15),vec3(0.38,0.32,0.29),suite));
	float occlusion = 0.0;
	float framing = 0.0;
	float lintel = 0.0;
	float grit = 0.0;
	float interior = 0.0;
	float recess = 1.0;
	float edging = 0.0;
	float division = warehouse ? 1.0 : step(0.31,style);
	float weather = 0.0;
	vec3 minerals = vec3(1.);
	vec3 scan = vec3(0.);
	vec2 normal_xy = vec2(0.);
	float lime = 0.;
	float drip = 0.;
	float wear = 0.;
	float seal = 0.;
	float edge_light = 0.;
	float joints_shadow = 0.;
	float grime = 0.;
	float casing = 0.;
	float block_depth = 0.;
	float cut_grain = 0.;
	// Use the same world origin on stepped floors. All four elevations
	// have right-handed tangents and the V axis of the photos points down.
	vec3 axis = wall>.5 ? vec3(face.z,0.,-face.x) : vec3(1.,0.,0.);
	vec3 up_axis = cross(face,axis);
	vec2 p = vec2(dot(world,axis),-dot(world,up_axis)) + skin.gb*5.7;
	vec2 dp_x = dFdx(p);
	vec2 dp_y = dFdy(p);
	float px = max(.0015,max(length(dp_x),length(dp_y)));
	if (range_m < 268.0) {
		// Factory brick, fired clay, honed tiles, poured panels and
		// stucco. A given lot keeps the same scan through every setback.
		int finish = warehouse ? int(skin.g > .55) :
			(office ? (skin.b < .48 ? 3 : 2) : (skin.g < .32 ? 2 : 4));
		if (wall < .5) {finish=3;}
		vec2 projected = vec2(-dot(ray,axis),dot(ray,up_axis))/max(.31,-dot(face,ray));
		minerals = facade_material(finish,p,dp_x,dp_y,projected,scan,normal_xy);
		grit = dot(minerals,vec3(.28,.53,.19))-1.;
		if (finish < 2) {
			// Lime mortar is less saturated than the surrounding kiln
			// fired surface. Let worn joints and chipped bricks catch light.
			lime = smoothstep(.045,.41,minerals.b-minerals.r-scan.z*.40)*close_up;
			minerals = mix(vec3(1.+grit),minerals,.52);
		} else {
			minerals = vec3(1.+grit*(finish==4 ? 1.61 : 1.32));
		}
		float rain_shadow = mineral_field(p*vec2(.59,.17)+skin.gb*3.1);
		float mottling = mineral_field(p*vec2(.24,.37)-skin.bg*8.9);
		wear = close_up*(mottling*.62+rain_shadow*.38-.50);
		minerals = mix(vec3(1.),clamp(minerals,vec3(.27),vec3(1.91)),close_up);
		minerals *= 1.+scan.x*.65+wear*(office?.21:.38);
		vec2 reveal = pane-aperture;
		float edge = max(reveal.x,reveal.y);
		float fine = close_up * (1.0-smoothstep(0.055,0.22,aa.y))*wall;
		float width_aa = max(aa.x,aa.y);
		framing = line(edge,0.024,width_aa)*fine;
		framing = max(framing,line(pane.x,0.011,aa.x)*glazing*fine*division);
		float bar = line(cell.y-(office?0.715:0.604),0.010,aa.y);
		if (warehouse) {
			bar += line(pane.x-0.18,0.009,aa.x)+line(cell.y-0.41,0.009,aa.y);
		}
		framing = max(framing,min(1.0,bar)*glazing*fine);
		lintel = line(pane.y-aperture.y-0.037,0.019,aa.y)*line(pane.x,aperture.x+0.052,aa.x)*fine;
		float ledge = line(pane.x,aperture.x+0.064,aa.x)*(1.0-smoothstep(0.018,0.108,abs(0.44-aperture.y-cell.y)));
		float border = 1.0-smoothstep(0.01,0.13,abs(edge));
		float eaves = 1.0-smoothstep(0.08,0.65,0.5*mass.y-local.y);
		float joints = line(0.5-pane.x,0.009,aa.x)+line(0.5-pane.y,0.011,aa.y);
		occlusion = (0.29*border+0.39*ledge+eaves*0.52+(office ? joints*0.39 : 0.0))*fine;
		float stain = smoothstep(0.62,0.98,mineral_field(p*vec2(2.35,0.25)));
		weather = stain*fine;
		if (range_m<70.0) {
			float strip = mineral_field(p*vec2(9.3,0.79));
			float weep = line(reveal.x,0.036,aa.x+0.028);
			float below = 1.0-smoothstep(0.0,0.12+0.28*suite,0.5-aperture.y-cell.y);
			float near_fade = wall*(1.0-smoothstep(.012,.078,px));
			float deposit = mineral_field(p*vec2(19.5,1.82));
			float sill_run = below*step(cell.y,0.5-aperture.y)*weep;
			drip = near_fade*(.21+.79*deposit)*min(1.,sill_run+.61*eaves+.39*stain);
			// Surface deposits gather against the gasket and wash down in
			// vertical threads. Keep the center of each pane mostly clear.
			float edge_dust = 1.-smoothstep(.02,.17,-edge);
			grime = near_fade*(.43*edge_dust+.27*(1.-cell.y)+.40*stain)*deposit;
			if (wet) {
				float bead = smoothstep(.57,.88,mineral_field(p*vec2(54.,5.3)))*near_fade;
				grime += bead*.26;
				bounce = normalize(bounce + axis*(bead-.17*near_fade)*.013);
			}
			if (finish==3) {
				// Casting holes in precast panels, centered on each joint.
				vec2 hole = abs(pane-vec2(.44,.432))*vec2(width/bays,3.08);
				float ring = length(hole);
				float tie = line(ring,.018,px);
				joints_shadow = near_fade*(.59*tie-.13*line(ring-.024,.003,px));
			}
			weather += (1.0-smoothstep(31.0,70.0,range_m))*wall *
				strip*(weep*below*step(cell.y,0.5-aperture.y)+border*0.21+eaves*0.93);
			// Raised seams and restrained highlights on folded metal panels.
			if (office) {
				float fluting = line(fract(grid.x*12.0)-0.5,0.19,aa.x*12.0);
				float panel = room_lottery(floor(grid)+origin);
				stone *= 1.0+wall*(0.22*(panel-0.5)+0.19*(fluting-0.5)*(1.0-smoothstep(0.011,0.045,aa.x)));
			}
		}
		stone *= 1.0-weather*.22;
		// Use metres for the recess, then normalise to one unit room.
		// The ray projected on the wall points up when seen from below.
		vec2 depth = vec2(side?ray.z:ray.x,ray.y)/max(0.18,abs(dot(face,ray)));
		vec2 across = depth/vec2(width/bays,3.08);
		vec2 deep = cell+across*(office?0.062:0.147);
		vec2 reveal_edge = abs(deep-0.5)-aperture;
		if (warehouse && pier>.5 && cell.y>.5) {
			float top = min(1.,abs(deep.x-.5)/aperture.x);
			float base_curve = min(1.,pane.x/aperture.x);
			reveal_edge.y += .128*(top*top-base_curve*base_curve);
		}
		// Recess returns have their own color, depth cue and shadow.
		vec2 bay_size = vec2(width/bays,3.08);
		vec2 inside = -reveal_edge*bay_size;
		float lip = min(inside.x,inside.y);
		float inset_wall = 1.-smoothstep(.028-px*.52,.028+px*.52,lip);
		casing = inset_wall*fine*glazing;
		seal = line(lip-.044,.009,px)*fine*glazing;
		edge_light = line(lip-.060,.004,px)*fine*glazing;
		recess = 1.-fine*(.15+.21*(1.-max(0.,window_facing)))*(1.-smoothstep(.03,.25,lip));
		edging = line(edge+0.019,0.005,width_aa)*fine;
		float below_sill = line(pane.x,aperture.x+.063,aa.x)*step(cell.y,.5);
		float sill_depth = (0.5-aperture.y-.053-cell.y)*3.08;
		float sill_shadow = exp(-max(sill_depth,0.)*9.)*smoothstep(-px,px,sill_depth);
		occlusion+=below_sill*sill_shadow*.43*fine;
		// Individually cut radial stones around arch windows. The angular
		// courses terminate where the arch meets the straight vertical jambs.
		if (warehouse && pier>.5) {
			// A continuous dressed-stone jamb joins the radial arch at its
			// spring line. Sills have a separate quarter-round drip edge.
			float lip_x = (pane.x-aperture.x)*bay_size.x;
			float jamb_y = (cell.y-.50)*3.08;
			float spring = (.355-.128)*3.08;
			float jamb = line(lip_x-.123,.077,px)*fine*
				(1.-smoothstep(spring+.058-px,spring+.058+px,jamb_y))*smoothstep(-1.21-px,-1.21+px,jamb_y);
			float cap_mould = line(jamb_y-spring-.024,.045,px)*line(lip_x-.11,.132,px)*fine;
			float blocks = line(fract((jamb_y-spring+.046)*2.20+.5)-.5,.012,px*2.2);
			float voussoir = atan((cell.x-.5)*bay_size.x,.89+(cell.y-.75)*3.08);
			float wedge = voussoir*10.4+.5;
			float joint = line(fract(wedge)-.5,.041,px*9.);
			// Continue the arch down beyond the glass to meet the capital.
			float arch_distance = (pane.y-aperture.y)*3.08+max(0.,lip_x)*.84;
			float bed = line(arch_distance-.143,.088,px)*line(pane.x,aperture.x+.20/bay_size.x,aa.x)*step(.5,cell.y)*fine;
			bed *= 1.-smoothstep(.18-px,.20+px,lip_x);
			float sill = line(sill_depth+.026,.086,px)*line(pane.x,aperture.x+.081,aa.x)*step(cell.y,.5)*fine;
			lintel = max(max(jamb,bed),max(cap_mould,sill));
			block_depth = bed*(.16*(room_lottery(vec2(floor(wedge),floor_seed))-.5)-joint*.42);
			block_depth += cap_mould*.13-jamb*(.13+.33*blocks+.22*line(lip_x-.09,.007,px));
			block_depth += sill*(.11-.32*line(sill_depth-.033,.008,px));
		}
		if (lintel>.01 || framing>.01) {
			// Cut limestone and painted steel must not inherit brick joints.
			cut_grain = mineral_field(p*vec2(48.,58.))-.5;
			cut_grain *= 1.-smoothstep(.005,.034,px);
		}
		if (shift<1. && glazing>0.01 && range_m<182.0 && width_aa<.139) {
			interior = (1.0-smoothstep(92.0,182.0,range_m))*(1.0-smoothstep(0.051,0.139,width_aa));
			vec3 furniture;
			if (warehouse) {
				furniture=evening_room(clamp(deep,vec2(0.),vec2(1.)),across,suite,floor_seed,
					width_aa,true,workshop_bay(grid,bays,floor_offset,skin.b,suite),width/bays,TIME)*vec3(.68,.73,.82);
				blind=0.;
			} else {
				furniture=suite_interior(deep,across*(office?3.15:2.32),suite,floor_seed,
					tint_light,office,powered,width_aa);
				vec2 shade_uv=(deep+across*.072-.5)/(2.*aperture)+.5;
				float coverage;
				furniture=window_shades(furniture,shade_uv,suite,floor_seed,width_aa,
					office,tint_light,powered,coverage);
				blind=mix(blind,coverage,interior);
			}
			room = mix(room,art_color(furniture),interior);
		}
		if (gas_rt && glazing > 0.1 && range_m < 126.0) {
			vec3 image = trace_city(world+bounce*0.10,bounce,0.065+weather*0.13+grime*.16);
			reflected = mix(reflected,image,0.91*(1.0-smoothstep(75.0,126.0,range_m)));
		}
	}
	// Keep the large structural detail beyond the range of the interior
	// parallax pass. Reflect a band of neighboring roofs and vary the angle
	// and transmittance of the glass between rows of panes.
	float skin_fade = wall*structure;
	float vertical = line(0.5-pane.x,(office ? 0.050 : 0.026)+pier*0.053,aa.x);
	float course = line(cell.y-0.085,0.045,aa.y);
	float inset = line(pane.x,0.018,aa.x);
	float rib = line(pane.y-aperture.y,0.026,aa.y);
	float cap = 1.0-smoothstep(0.18,0.58,mass.y*0.5-local.y);
	float shade = 1.0-smoothstep(0.0,0.19,abs(cell.y-0.18));
	float band = smoothstep(0.25,0.39,style)*(1.0-smoothstep(0.41,0.59,style));
	vec3 bracing = art_color(mix(cladding,vec3(.09,.135,.19),.54));
	// Deep piers enclose paired bays. Horizontal ribbon buildings have
	// contrasting spandrel bands and continuous narrow glazed strips.
	float ledge_band = line(cell.y-0.107,0.053,aa.y);
	float shaft = line(0.5-pane.x,0.156,aa.x);
	float stripe = line(0.5-pane.x,0.043,aa.x);
	float return_side = step(0.91,abs(along)*2.0/width);
	vec3 pier_paint = art_color(mix(reveal_color,cladding,.2));
	float reveal_aa = max(.001,aa.x);
	float shaft_lip = line((.5-pane.x)-.143,.013,reveal_aa);
	float pier_joint = line(cell.y-.153,.004,aa.y);
	float carving = pier*skin_fade*shaft;
	float tangent_sun = (side ? gas_sun.z : gas_sun.x)*sign(cell.x-.5);
	pier_paint *= 1.+.22*shaft_lip*tangent_sun-.29*pier_joint+.12*stripe;
	stone = mix(stone,pier_paint,carving*(warehouse?.27:.57));
	stone *= 1.-pier*skin_fade*line((.5-pane.x)-.164,.009,aa.x)*.27;
	stone = mix(stone,bracing,ribbon*skin_fade*ledge_band*0.69);
	stone *= 1.0-skin_fade*(0.27*return_side+0.24*line(cell.y-0.041,0.021,aa.y));
	stone *= 1.0-skin_fade*(0.18*shade+0.21*course+0.09*vertical+0.095*floor_seed);
	stone = mix(stone,bracing,skin_fade*clamp(cap*0.91+vertical*(office?0.69:0.43)+band*course*0.8,0.0,1.0));
	framing = max(framing,glazing*skin_fade*min(0.95,0.72*inset*division+0.67*rib));
	float along_ray=side?bounce.z:bounce.x;
	float reflected_bay=along+along_ray*24.0/max(0.48,abs(dot(face,bounce)));
	float silhouette=room_lottery(vec2(floor(reflected_bay/9.7),origin.x+origin.y));
	float skyline=smoothstep(.13,.55,upper+.5*bounce.y-.38*silhouette+.08*floor_seed);
	float shade_in_glass=mix(.26+.26*suite,1.04+.12*suite,skyline);
	float far_glass=smoothstep(90.0,181.0,range_m);
	reflected *= mix(1.0,shade_in_glass,far_glass);
	float beam=smoothstep(.12,.91,window_facing);
	reflected*=1.0+far_glass*(.24*beam+.16*floor_seed);
	// Preserve a neutral grazing highlight over the tinted coatings.
	float grazing=pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	vec3 filter_color=art_color(mix(vec3(1.0),coating,office?.78:.54));
	reflected*=mix(filter_color,vec3(1.0),.45*grazing);
	reflected+=art_color(vec3(1.,.87,.67))*sun_glint*gas_sun.w*1.35;
	float lamp_power=on;
	vec3 span=vec3(0.);
	float floor_key=0.;
	if (shift>0.) {
		if(office){
			float row=max(0.,floor(grid.y)+floor_offset);
			float tower_key=office_key(origin,0.,0.);
			floor_key=office_key(origin,row,1.);
			span=office_span(grid,bays,floor_key,origin,row,face.xz);
			vec4 light=office_lamp(span,floor_key,tower_key,suite);
			lamp_power=light.a;
			tint_light=light.rgb;
		}else{
			lamp_power=suite_power(floor(grid.x),suite,floor_seed,style,false);
			tint_light=suite_lamps(suite,floor_seed,style,false);
		}
		on=smoothstep(.0,.37,lamp_power);
	}
	vec3 lamp_tone = art_color(tint_light);
	// Reflect the open sky most strongly on the upper floors. Street
	// retail and occupied rooms remain visible from the pavement.
	float clarity = office ? .077*(1.-upper)+.048*floor_seed : .036*(1.-upper);
	float mirror = min(.956,(office ? .68 : .407)+.53*grazing-.17*blind-clarity*(1.-grazing));
	vec3 glass = mix(room,reflected,mirror);
	// Compute both interior passes only on floors currently changing.
	vec3 daytime=glass;
	if(shift>0. && office){
		if(glazing>.001){
			vec2 drift=vec2(side?ray.z:ray.x,ray.y)/max(.18,abs(dot(face,ray)));
			drift/=vec2(width/bays,3.08);
			glass=office_glass(span,grid,drift,aa,floor_key,suite,tint_light,lamp_power,
				reflected,grazing,art_color(coating),width*span.y/bays,TIME,face.xz);
			if(!gas_rt && range_m<217.){
				vec3 opposite=opposite_wall(world,bounce,face,aa.y+.018);
				glass+=opposite*(1.-on*.87)*(1.-smoothstep(124.,217.,range_m))*(.54+.46*grazing);
			}
			glass*=1.-.35*smoothstep(119.,681.,range_m);
		}
	}else if (shift>0. && glazing>.001) {
		float pixel=max(aa.x,aa.y);
		vec2 drift=vec2(side?ray.z:ray.x,ray.y)/max(.18,abs(dot(face,ray)));
		drift/=vec2(width/bays,3.08);
		vec2 start=clamp(cell+drift*.147,vec2(0.),vec2(1.));
		vec3 image=vec3(.19,.21,.27);
		if(lamp_power>.005 || pixel<.049){
			float corridor=lamp_power>.21?width/bays:0.;
			vec3 view=evening_room(start,drift,suite,floor_seed,pixel,warehouse,
				workshop_bay(grid,bays,floor_offset,skin.b,suite),corridor,TIME);
			if(!warehouse){
				vec2 shade_uv=(start+drift*.072-.5)/(2.*aperture)+.5;
				view=window_shades(view,shade_uv,suite,floor_seed,pixel,false,vec3(1.),on,blind);
			}else{
				blind=0.;
			}
			image=art_color(view);
		}
		glass=reflected*(.24+.11*upper+.55*grazing)*(1.-on*.43);
		if (!gas_rt && range_m<217.) {
			vec3 opposite=opposite_wall(world,bounce,face,aa.y+.018);
			glass+=opposite*(1.-on*.87)*(1.-smoothstep(124.,217.,range_m))*(.54+.46*grazing);
		}
		glass+=art_color(coating)*(.037+.029*upper)+min(image,vec3(.29))*.067;
		float glow=ceiling_wash(cell,suite,aa.y)*(1.-.84*blind);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec3 emission=lamp_power*(image*.82+.045+glow*.16);
#else
		vec3 emission=lamp_power*(image*1.66+.057+glow*.17);
#endif
		glass+=mix(vec3(1.),lamp_tone,.69)*emission*(1.-.54*grazing);
		glass*=1.-.19*smoothstep(163.,706.,range_m);
	}
	// For foreshortened banks the next bay may be only a fraction
	// of a pixel away. Keep the central office in full detail. Fade
	// across the shared jamb instead of crossing the light switch.
	if(shift>0. && glazing>.001 && max(aa.x,aa.y)>.035){
		vec2 adjacent=vec2(line(1.-pane.x,aperture.x,filter_size.x),
			line(1.-pane.y,aperture.y,filter_size.y));
		vec2 weight=adjacent*cover.yx;
		float neighbor=max(weight.x,weight.y);
		if(neighbor>.002){
			vec2 dir=weight.x>=weight.y?vec2(sign(cell.x-.5),0.):vec2(0.,sign(cell.y-.5));
			vec2 index=floor(grid)+dir;
			if(index.x>=0. && index.x<bays && index.y>=0. && index.y<mass.y/3.08-.5){
				float amount=neighbor*shift*smoothstep(.035,.093,max(aa.x,aa.y));
				vec3 across=adjacent_light(index,bays,style,office,reflected,grazing);
				across*=1.-(office?.35:.19)*smoothstep(119.,681.,range_m);
				glass=mix(glass,across,amount/(glazing+amount));
				glazing+=amount;
			}
		}
	}
	// Glazing is installed in batches. Group a few neighbouring panes,
	// then blend to the average coating below a pixel. Keep the same
	// tint through changes of weather, camera and occupancy.
	float unit_tint=room_lottery(floor((grid+vec2(1.,floor_offset))/vec2(3.,2.))+origin);
	float visible_bays=1.-smoothstep(.11,.36,max(aa.x,aa.y));
	float mix_tint=(unit_tint-.5)*visible_bays*structure;
	vec3 batch_tint=mix(vec3(1.),vec3(1.)+vec3(.22,.09,-.10)*mix_tint,office?.93:.52);
	glass=mix(daytime,glass,shift);
	glass*=batch_tint*(1.+mix_tint*mix(.32,.13,shift));
	glass *= recess*(1.-.69*seal-.19*grime);
	glass += (.18*edge_light+.065*grime)*reflected;
	glass *= 1.-casing;
	vec3 trim = mix(reveal_color, cladding, warehouse?.34:.24);
	// On older piers the contrast comes from the bond and the stone
	// coping, not the flat accent paint used on modern glass towers.
	stone *= minerals;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Keep the contrast of the same brick and concrete on the tower
	// batches. The scan fades to one before the distant flat colour takes over.
	stone *= mix(vec3(1.),minerals,warehouse?.156:.32);
	// Joinery catches light on the upper lip. Keep the opposite return
	// dark until both edges are smaller than one projected pixel.
	float edge_scale=wall*(1.-smoothstep(.032,.18,px));
	float sill_lip=line(cell.y-.162,.017,aa.y)-line(cell.y-.123,.014,aa.y);
	stone*=1.+edge_scale*sill_lip*.38;
	glass*=1.-edge_scale*.27*line(.5-pane.x,.063,aa.x);
#endif
	vec3 mortar = art_color(mix(cladding,vec3(.87,.82,.73),.73));
	stone = mix(stone,mortar*(.79+.21*upper+.22*grit+scan.x),lime*.81*(1.-.76*shaft*pier));
	stone = mix(stone,art_color(trim)*(1.+cut_grain*.26+block_depth-.32*weather+.15*wear),lintel*.99);
	stone *= 1.-joints_shadow;
	stone *= 1.-vec3(.25,.32,.39)*drip*(wet?1.43:1.);
	stone *= 1.-(wet?.13:.04)*lime;
	stone *= 1.0-clamp(occlusion,0.0,0.73);
	stone *= 1.0 - line(cell.y-0.04,0.022,aa.y)*wall*0.21;
	float outer_edge = smoothstep(0.36,0.49,abs(along)/width);
	float tint = office ? 1.0 : 0.65;
	stone = mix(stone,stone*vec3(0.68,0.71,0.75),outer_edge*tint);
	float pitting=.0;
	float rough_lime=.0;
	if(range_m<185.){
		float age=(warehouse?.91:(office?.37:.68))*(1.-smoothstep(104.,185.,range_m));
		float path=clamp(.21+weather+.65*drip+.37*outer_edge,.0,1.);
		stone=stone_finish(stone,p,dp_x,dp_y,skin.gb*7.,age,office?.43:.86,
			path,wet?1.:0.,warehouse?.04:.47,pitting,rough_lime);
	}
	vec3 metal = art_color(mix(vec3(0.105,0.145,0.183),cladding,office?.31:.23));
	// Deposit dirt below the outside ends of the sill. Screen-space
	// derivatives keep the thin drip marks out of the distant skyline.
	float sill_end=abs(pane.x-aperture.x+.017);
	float stream=(1.-smoothstep(.008,.043+aa.x,sill_end))*visible_bays;
	float apron=1.-smoothstep(.0,.13+.17*suite,abs(.5-aperture.y-cell.y));
	float residue=stream*apron*skin_fade*(.3+.7*weather)*(.34+.66*suite);
	stone*=vec3(1.)-vec3(.29,.334,.38)*residue;
	metal = mix(metal,art_color(vec3(0.48,0.35,0.21)),bronze);
	metal *= 1.0+cut_grain*.19-weather*.29+.81*edging;
	float covered = 1.0-framing;
	vec3 reveal_wall = mix(stone,metal,office?.81:.31)*(.54+.25*window_facing);
	glass=pane_finish(glass,film,reflected);
	vec3 surface = mix(stone,glass*.31+reveal_wall*casing,glazing);
	if (face.y > 0.5) {
		vec2 roof = world.xz * vec2(0.75,0.31);
		float seam = line(fract(roof.x)-0.5,0.012,aa.x)+line(fract(roof.y)-0.5,0.012,aa.y);
		surface = art_color(vec3(0.32,0.32,0.33))*(1.0 + grit - 0.18*seam);
	}
	// Structural features stay aligned to the facade, rather than
	// repeating once per window. Filter narrow bands at distance.
	float feature=0.0;
	float outline=0.0;
	float edge_x=width*.5-abs(along);
	float x_aa=aa.x*width/bays;
	float rim=1.0-smoothstep(.18-x_aa,.32+x_aa,edge_x);
	if(office && pattern_id==0.0 && installed!=2.) {
		vec2 diagonal=vec2(along*.167)+vec2(1.,-1.)*(world.y*.083);
		vec2 widths=max(fwidth(diagonal),vec2(.003));
		vec2 ribs=vec2(line(fract(diagonal.x)-.5,.019,widths.x),line(fract(diagonal.y)-.5,.019,widths.y));
		feature=max(ribs.x,ribs.y);
	}else if (pattern_id==1.0 || pattern_id==4.0){
		float vertical_bar=line(0.5-pane.x,.058,aa.x);
		float pair=smoothstep(.5-aa.x,.5+aa.x,abs(mod(grid.x+1.,2.)-1.));
		feature=max(rim,vertical_bar*pair);
		outline=feature*line(.5-pane.x,.016,aa.x);
	}else if(pattern_id==2.0 || pattern_id==6.0){
		float floor_pair=mod(grid.y+1.,3.)-1.;
		feature=line(floor_pair-.112,.086,aa.y);
		outline=line(floor_pair-.198,.024,aa.y);
	} else if (pattern_id==7.0){
		feature=max(rim,line(pane.y-.433,.045,aa.y));
	}else{
		feature=rim;
	}
	feature*=skin_fade*(1.0-smoothstep(.24,.38,max(aa.x,aa.y)));
	outline*=feature;
	vec3 enamel=art_color(reveal_color)*(.88+.11*upper+.22*outline);
	enamel *= 1.+(.08*grit+wear*.28)*close_up-.27*drip;
	float exposed = (1.-glazing*(1.-casing))*covered*(1.-feature)*(1.-.98*lintel);
	float exposed_glass = glazing*covered*(1.-feature)*(1.-casing);
	ALBEDO = mix(mix(surface,metal,framing),enamel,feature);
	float relief_profile=.0;
	float casing_coverage=.0;
	float casing_metal=.0;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	if(wall>.5 && range_m<166.){
		vec2 size_m=vec2(width/bays,3.08);
		vec2 opening=(pane-aperture)*size_m;
		vec2 position_m=vec2(along,world.y);
		float family=warehouse?0.:(office?2.:1.);
		vec4 profile=window_section(opening,position_m,dp_x,dp_y,cell.y>.5,
			family,warehouse && pier>.5,range_m,px);
		if(glazing>.1 && profile.a<.999 && max(opening.x,opening.y)<-.03){
			vec4 sash=sash_section(cell,size_m,position_m,dp_x,dp_y,family,division,px,range_m);
			profile+=sash*(1.-profile.a);
		}
		float mix_trim=clamp(profile.b/max(profile.a,.001),.0,1.);
		float clear=1.-feature;
		vec3 stone_edge=art_color(mix(trim,vec3(.784,.731,.647),warehouse?.57:(office?.18:.52)));
		vec3 base_metal=metal*.74+art_color(vec3(.233,.237,.239))*.26;
		// Profile luminance is premultiplied by coverage. Use the same
		// mask to block reflections from the pane and its room.
		vec3 applied=mix(base_metal,stone_edge,mix_trim)*profile.g*2.;
		applied*=1.-.09*weather-.25*drip-(wet?.168:.0);
		casing_coverage=profile.a*clear;
		casing_metal=casing_coverage*(1.-mix_trim);
		ALBEDO=ALBEDO*(1.-casing_coverage)+applied*clear;
		relief_profile=profile.r*.054*clear;
		exposed*=1.-casing_coverage;
		exposed_glass*=1.-casing_coverage;
	}
#endif
	EMISSION = glass*glazing*covered*mix(.78,1.32,shift)*(1.0-feature);
	EMISSION*=1.-casing_coverage;
	EMISSION+=enamel*(outline*.39+feature*.047)*mix(.19,1.,exterior);
	vec3 gallery=balcony_shade(local,mass,along,width,skin,face,floor_offset,range_m,office,warehouse);
	ALBEDO*=1.-gallery.x;
	EMISSION*=1.-gallery.x*.41;
	// The actual steel kits sit outside the building. Contact darkening
	// is measured inward from the column and under the cantilever.
	float beam_shadow=.0;
	float edge_shade=.0;
	float knee=.0;
	if(installed>=.0 && wall>.5){
		float above_base=local.y+mass.y*.5-.1;
		float height_m=above_base+floor_offset*3.08;
		float present=smoothstep(3.22,3.52,height_m);
		if(installed==4.){
			float y=mod(grid.y-.5,3.)-1.5;
			float datum=above_base-y*3.08;
			float valid=step(1.,datum)*step(datum,mass.y-.13);
			beam_shadow=(1.-smoothstep(.041,.69+aa.y,abs(y)))*valid;
		}else if(installed==2.){
			float front=mod(round((skin.r-.88)/.036),2.);
			float start=floor_offset>.5?1.:2.;
			float course_id=floor((grid.y-start)/4.);
			float mid=(start+4.*course_id+2.)*3.08;
			if(course_id>=.0 && mid+6.16<=mass.y && (side ? front<.5 : front>.5)){
				float rise=abs(above_base-mid);
				float extent=width*.476;
				float leg=abs(abs(along)-extent*(1.-rise/6.068));
				float blur=max(.014,min(.37,max(x_aa,aa.y*3.08)));
				edge_shade=1.-smoothstep(.07-blur,.31+blur,leg);
				vec2 delta=vec2(abs(along)-extent,above_base-mid);
				knee=1./(1.+dot(delta,delta)*6.);
			}
		}else if(installed!=6.){
			float leg=(installed==1. || installed==3.)?.394:.23;
			edge_shade=present*(1.-smoothstep(leg-.093,leg+.48,edge_x));
		}
		float drop=(.57*beam_shadow+.49*edge_shade)*structure;
		ALBEDO*=1.-drop;
		EMISSION*=1.-drop*.53;
	}
	if (exterior>0. && wall>.5) {
		vec3 indoor_light=EMISSION;
		// Light bouncing off the reveals, and a few continuous recessed
		// strips or shielded uplights at the structural piers of tall buildings.
		vec2 bay_m=vec2(width/bays,3.08);
		vec2 gradient=vec2((face.z-face.x)*normal_xy.x,normal_xy.y);
		vec3 substrate=mix(ALBEDO,metal,framing);
		vec3 light_field=reveal_wash((cell-.5)*bay_m,aperture*bay_m,gradient,
			substrate,lamp_power,lamp_tone);
		// Ease each single-bay approximation to zero before a neighbouring
		// suite can take over. A closed blind should not produce a hard cut
		// through the middle of a shared pier.
		light_field*=smoothstep(.0,.095,.5-max(pane.x,pane.y));
		float response=structure*(1.-.954*exposed_glass)*(1.-.69*gallery.x);
		EMISSION+=light_field*response*shift;
		vec3 down=art_color(vec3(1.,.766,.46))*gallery.y+art_color(vec3(.63,.81,1.))*gallery.z;
		EMISSION+=down*(.12+1.29*ALBEDO)*(1.-.77*exposed_glass);
		float top_m=mass.y*.5-local.y;
		float ledge=1.-smoothstep(.12,1.83,top_m);
		float from_ground=local.y+.5*mass.y-.1+floor_offset*3.08;
		float foot=1.-smoothstep(3.18,10.,from_ground);
		float uplight=1.-smoothstep(.12,.59+foot*.2,pane.x);
		vec3 flood=art_color(mix(vec3(1.,.54,.25),vec3(.32,.67,1.),step(.44,style)));
		// Flood the first two storeys from the shop marquee. Space the
		// fittings along the piers and let the surface relief catch the light.
		float dx=(.5-pane.x)*bay_m.x;
		float dy=from_ground-3.38;
		float cone=wall_beam(vec2(dx,dy),.37,8.71)*step(0.,dy);
		float slope=clamp(.98-gradient.y*1.32-abs(gradient.x)*.49,.31,1.68);
		EMISSION+=flood*(.12*uplight*foot+cone*slope*(.11+ALBEDO*1.1))*response;
		// A staggered row of shielded lights in the masonry at intermediate floors.
		if(!office && design<.682 && structure>.001){
			float row=mod(grid.y+floor_offset+1.5+floor(skin.g*3.),3.)-1.5;
			float level=from_ground-row*3.08;
			float permit=step(6.,level)*step(.63,top_m+row*3.08);
			float x0=abs(along)-(width*.5-width/bays);
			vec2 at=vec2(x0,row*3.08);
			float throw_m=wall_beam(at,at.y>.0?.41:.29,at.y>.0?4.2:2.42);
			float shade_lip=line(at.x,.114,x_aa)*line(at.y,.159,aa.y*3.08);
			float core=shade_lip*line(abs(at.y)-.113,.019,aa.y*3.08);
			vec3 lamp=art_color(mix(vec3(1.,.606,.294),vec3(1.,.848,.578),skin.b));
			float n=clamp(.87-dot(gradient,at/max(.15,length(at)))*1.59,.24,1.81);
			float cove=1./(1.+dot(at,at)*18.);
			float fac=permit*structure*(1.-smoothstep(.069,.212,aa.y));
			EMISSION+=lamp*(throw_m*(.13+ALBEDO*1.71)*n+.31*cove)*(1.-exposed_glass*.85)*fac;
			ALBEDO=mix(ALBEDO,metal*.47,shade_lip*fac);
			EMISSION=mix(EMISSION,lamp*(.062+2.1*core),shade_lip*fac);
		}
		if (mass.y>19.) {
			float signature=fract(style*7.19);
			vec3 tube=art_color(mix(vec3(.27,.96,.91),vec3(1.,.42,.19),smoothstep(.29,.74,signature)));
			if (signature<.2)tube=art_color(vec3(.45,.61,1.));
			else if (signature>.88)tube=art_color(vec3(1.,.22,.46));
			float strip=line(edge_x-.215,.052,max(.034,x_aa));
			float border=strip*step(.63,design)*smoothstep(4.,13.,world.y);
			float corner=1.-smoothstep(.18,1.88,edge_x);
			if(installed>=.0){
				// Real diffusers replace painted edges on the new assemblies.
				corner*=.21;
				border=.0;
				EMISSION+=art_color(vec3(.95,.764,.56))*(.069*beam_shadow*exposed+.194*knee);
				EMISSION+=.043*edge_shade*(.164+ALBEDO)*lamp_tone;
			}
			EMISSION+=tube*(.97*border+.22*corner*ledge+.094*corner*step(.63,design)*upper)*structure;
			EMISSION+=tube*ledge*(.22+.11*uplight)*(1.-glazing);
		}
		EMISSION=mix(indoor_light,EMISSION,exterior);
	}
	float matte = wet ? 0.39 : (office ? 0.58 : 0.82);
	float rough_glass = (wet ? 0.107 : 0.163+suite*0.069)+grime*.19;
	float mineral_roughness = matte+scan.y+.27*grit+.09*lime-drip*(wet?.18:.01)+rough_lime;
	ROUGHNESS = clamp(mix(mix(mineral_roughness,.36,max(framing,feature)),rough_glass,exposed_glass)+weather*.11,.09,.98);
	AO = 1.-clamp(exposed*(occlusion*.53-scan.x*.81)+.34*casing+.24*seal,0.,.78);
	// Micro-bevels on glazing bars, the gasket, sills and panel relief.
	float lift = .021*feature+.007*framing+.021*lintel+.017*block_depth-.005*seal;
	lift += .019*carving-.012*exposed_glass-.002*joints_shadow;
	lift = lift*(1.-casing_coverage)+relief_profile+pitting*exposed;
	vec3 u = cross(dFdy(VERTEX),NORMAL);
	vec3 v = cross(NORMAL,dFdx(VERTEX));
	float det = dot(dFdx(VERTEX),u);
	vec3 slope = (u*dFdx(lift)+v*dFdy(lift))*sign(det)/max(0.000001,abs(det));
	float bump_strength = exposed*(warehouse ? 1.27 : .88)+.14*feature;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	bump_strength*=1.+.31*(1.-smoothstep(.016,.06,px));
#endif
	vec3 detail = (axis*normal_xy.x+up_axis*normal_xy.y)*bump_strength;
	detail *= 1.-smoothstep(.021,.122,px);
	detail += exposed_glass*bow_world;
	vec3 mapped = (VIEW_MATRIX*vec4(detail,0.)).xyz;
	// Filter subpixel bevels so thin highlights do not sparkle as
	// the camera moves. Keep broader stone relief over the middle LOD.
	float bevel_fade = 1.-smoothstep(.012,.068,px);
	// A depth discontinuity at the edge of a section can turn a single
	// pixel halfway toward the sky. Limit the slope of the unresolved lip.
	slope*=inversesqrt(1.+.85*dot(slope,slope));
	NORMAL = normalize(NORMAL+mapped-slope*close_up*.60*bevel_fade);
	ROUGHNESS = mix(ROUGHNESS,max(.36,ROUGHNESS),.64*(1.-bevel_fade));
	METALLIC = mix(.42*framing+.15*exposed_glass,office?.48:.09,feature);
	METALLIC=METALLIC*(1.-casing_coverage)+.49*casing_metal;
	ROUGHNESS=ROUGHNESS*(1.-casing_coverage)+(wet?.52:.74)*casing_coverage-.302*casing_metal;
	if(gas_city_power.x>.5){
		float current=city_supply(world);
		ALBEDO*=mix(.38,1.,current);
		EMISSION*=mix(.034,1.29,current);
	}
}
