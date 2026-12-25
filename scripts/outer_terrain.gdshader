shader_type spatial;
#include "res://scripts/formed_concrete.gdshaderinc"
uniform vec4 connectors[4];
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/river_channel.gdshaderinc"
#include "res://scripts/riverside_lanes.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"

#include "res://scripts/surface_relief.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"
#include "res://scripts/road_fines.gdshaderinc"
#include "res://scripts/road_grit.gdshaderinc"
#include "res://scripts/pavement_finish.gdshaderinc"
#include "res://scripts/ground_weather.gdshaderinc"
#include "res://scripts/traffic_wear.gdshaderinc"
#include "res://scripts/rain_puddles.gdshaderinc"
#include "res://scripts/turf.gdshaderinc"
#include "res://scripts/court_paving.gdshaderinc"
uniform sampler2DArray terrain_relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 horizon : source_color;
uniform bool wet=false;
uniform bool night=false;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D seashells : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D road : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D road_norm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paving : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paving_norm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_norm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand_norm : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

// Match Island.inland in island.gd. The small tide is visual only.
float inland(vec2 p){
	float r=700.0*length(p/vec2(834.0,667.0));
	p*=clamp(700.0/max(1.0,r),0.8,1.25);
	return 700.0-r+39.0*sin(p.y*0.0084+0.9)*cos(p.x*0.0063)+31.0*sin(p.x*0.013+p.y*0.005)+12.0*cos(p.y*0.023-p.x*0.010);
}

// The island batches all surfaces on a single mesh. Select the array
// layer before sampling so grass, ocean and distant blocks skip the scans.
vec2 terrain_scan(float layer, vec2 uv, vec2 dx, vec2 dy, vec2 slope,
		vec3 neutral, vec3 gain, float depth_scale, out vec3 response) {
	float fade = relief_weight(dx,dy);
	response = vec3(0.0);
	if (fade < 0.001 || depth_scale == 0.0) {
		return uv;
	}
	vec3 raw = textureGrad(terrain_relief,vec3(uv,layer),dx,dy).rgb;
	vec3 first = relief_response(raw,neutral,gain,fade);
	vec2 q = uv+slope*depth_scale*first.b;
	vec3 refined = textureGrad(terrain_relief,vec3(q,layer),dx,dy).rgb;
	response = relief_response(mix(raw,refined,0.56),neutral,gain,fade);
	return uv+slope*depth_scale*response.b;
}

// Fraction of a pixel covered by a stripe. Widening a smoothstep alone
// makes a subpixel stripe swell into a bright ribbon on a grazing view.
float paint_band(float offset, float radius, float footprint) {
	float pixel = max(0.015, footprint);
	return clamp(0.5 + (radius - abs(offset)) / pixel, 0.0, min(1.0, 2.0 * radius / pixel));
}

// Integrate the painted part of a repeating dash across the pixel. At
// one period or more this returns its average without temporal sparkle.
float paint_repeat(float phase, float gap, float footprint) {
	float pixel = clamp(footprint, 0.002, 1.0);
	vec2 ends = fract(phase) + vec2(-0.5, 0.5) * pixel;
	vec2 coverage = floor(ends) * (1.0 - gap) + max(vec2(0.0), fract(ends) - gap);
	return (coverage.y - coverage.x) / pixel;
}

void fragment(){
	vec2 p=world.xz;
	float shore=inland(p);
	if(shore < -1.12) discard;
	bool wharf=abs(p.x-138.0)<18.55 && abs(p.y)<670.0;
	float deck=wharf?bridge_edge(p):200.0;
	// Keep the road surface as the actual deck. Cut the rest of the
	// channel open so the water and masonry are visible below the street.
	if(wharf && shore>0.0 && river_bank(p)>0.0 && deck>.0) {discard;}
	vec3 eye=normalize(world-CAMERA_POSITION_WORLD);
	float dist=distance(world,CAMERA_POSITION_WORLD);
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	vec2 slope = floor_slope(-eye);
	vec3 scan = vec3(0.0);
	vec3 ground = vec3(0.0);
	vec3 bump = vec3(0.5,0.5,1.0);
	vec2 drift = ground_drift(p);
	// The two beach exposures change with wind and tide. Irregular
	// drifts carry dry shells and pale sand into the first rows of grass.
	if (shore > -1.6 && shore < 33.0) {
		vec2 strand = terrain_scan(2.0,(p+drift)*0.41,dx*0.41,dy*0.41,slope,
			vec3(0.859,0.988,0.633),vec3(1.8,1.8,0.83),0.0052,scan);
		vec2 dune = cross_grain(p)*0.275 - drift*0.32;
		float deposit = mineral_field(p*vec2(0.27,0.59)+drift);
		float split = smoothstep(0.18,0.85,deposit+0.71*drift.x);
		float bleached = smoothstep(1.6,11.0,shore+3.1*drift.y+deposit*2.3);
		vec3 sand_a = texture(sand,strand).rgb;
		vec3 sand_b = texture(sand,dune).rgb;
		ground = mix(sand_a,sand_b,split);
		ground *= mix(vec3(0.92,0.84,0.77),vec3(1.09,1.03,0.94),bleached);
		ground *= 0.94+0.11*deposit+drift.y*0.14;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		// Share the beach photograph with the grain normal on 16-unit GPUs.
		vec2 grain_step=1./vec2(textureSize(sand,0));
		vec2 grain_sample=vec2(textureGrad(sand,strand+vec2(grain_step.x,0.),dx*.41,dy*.41).g,
		                       textureGrad(sand,strand+vec2(0.,grain_step.y),dx*.41,dy*.41).g);
		bump.xy+=clamp((sand_a.g-grain_sample)*(1.3-.72*split),vec2(-.21),vec2(.21));
#else
		bump = mix(texture(sand_norm,strand).rgb,unrotate_grain(texture(sand_norm,dune).rgb),split);
#endif
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 shells=textureGrad(seashells,p*.467+.13*drift,dx*.467,dy*.467).rgb;
		float banks=smoothstep(.24,.71,deposit);
		float fragments=banks*smoothstep(.419,.58,shells.z);
		ground=mix(ground*(1.+.27*(shells.z-.284)),vec3(.79,.615,.427),.67*fragments);
		bump.xy+=(shells.xy-.5)*(.275+.57*fragments);
#endif
		scan *= 1.0-0.84*split;
	}
	float gloss=0.90;
	float reflectance=0.5;
	vec3 light=vec3(0.0);
	// A thin dark film persists after the swash draws back. The moving
	// sea above this strip owns the reflection and foam offshore.
	if(shore<5.5){
		float fringe=shore+.55*sin(.82*TIME+p.y*.37+p.x*.15)+1.12*drift.y;
		float film=1.-smoothstep(.1,5.5,fringe);
		vec3 n=normalize(vec3((bump.x-.5)*.21,1.,(bump.y-.5)*.21));
		vec3 ray=reflect(eye,n);
		vec3 sky=art_color(mix(gas_horizon,gas_sky,smoothstep(.0,.81,ray.y)));
		if(gas_rt && dist<130. && dot(p,ray.xz)<.0)sky=trace_city(world+vec3(0.,.11,0.),ray,.26);
		light=sky*(.13+.58*pow(1.-clamp(-eye.y,.0,1.),4.))*film;
		ground*=1.-.51*film;
		gloss=mix(.92,.17,film);
		scan*=1.-.81*film;
		bump.xy=mix(bump.xy,vec2(.5),.57*film);
	} else {
		vec2 axis=min(abs(mod(p,46.0)-23.0),abs(p));
		float line=min(axis.x,axis.y);
		float ring=abs(shore-39.0);
		// One cubic per quadrant. Project transverse distances onto the
		// normal so the lanes retain their width on the diagonals.
		vec4 route=connectors[(p.x<0.0?2:0)+(p.y<0.0?1:0)];
		float run=abs(route.y)>0.1 ? route.y : 1.0;
		float t=clamp((p.x-route.x)/run,0.0,1.0);
		float grade=6.0*t*(1.0-t)*route.w/run;
		float offset=(p.y-route.z-route.w*t*t*(3.0-2.0*t))*inversesqrt(1.0+grade*grade);
		float bend=length(vec2(p.x-route.x-run*t,offset));
		float straight_line=line;
		line=min(line,bend);
		float crossing=min(max(axis.x,axis.y),max(straight_line,bend));
		float width=max(0.009,fwidth(line));
		vec2 slab=abs(fract(p*0.55)-0.5);
		float seams = smoothstep(0.49,0.499,max(slab.x,slab.y))*(1.0-smoothstep(14.0,51.0,dist));
		float lawns=smoothstep(16.0,26.0,shore+drift.y*8.7)*(1.0-smoothstep(57.0,80.0,shore));
		float inner=step(72.0,shore)*smoothstep(6.75,7.8,line);
		float turf=max(lawns,inner);
		float sand_end=smoothstep(22.0,33.0,shore);
		float boulevard=1.0-smoothstep(4.48,4.55+width,ring);
		float avenue=(1.0-smoothstep(4.35,4.43+width,line))*smoothstep(36.0,39.0,shore);
		if (wharf && deck>0.0) {
			avenue*=1.0-smoothstep(119.4,121.0,min(p.x,276.0-p.x));
			turf*=1.0-smoothstep(119.4,121.0,min(p.x,276.0-p.x));
		}
		if(wharf && deck<=.0 && abs(p.y)>590.){
			// The coastal verges become paved walks over the channel.
			float crossing_mix=1.-smoothstep(16.03,16.37,abs(p.x-138.));
			turf*=1.-crossing_mix;
			sand_end=max(sand_end,crossing_mix);
		}
		bool riverside = p.x>=161.0 && p.x<=253.0 && p.y>=23.0 && p.y<=69.0;
		vec2 pocket = vec2(0.0);
		if (riverside) pocket = riverside_paving(p,axis,width,turf,avenue);
		float paved=max(boulevard,avenue);
		ivec2 tile=ivec2(floor(p/23.0))+ivec2(48);
		vec4 tree=texelFetch(gas_grid,tile+ivec2(0,192),0);
		bool court=tree.w>1.51 && line>6.74;
		if(court)turf=0.;
		float across=mix(line,ring,step(0.1,boulevard));
		if (sand_end > 0.0 && turf < 1.0 && paved < 1.0) {
			vec3 slab_scan;
			vec2 slab_uv = terrain_scan(1.0,(p+drift)*0.41,dx*0.41,dy*0.41,slope,
				vec3(0.967,0.862,0.619),vec3(6.5,4.6,2.59),0.0042,slab_scan);
			scan = mix(scan,slab_scan,sand_end);
			float batch = mineral_hash(floor(p*0.55));
			vec3 tint = cement_tint(floor(p/23.0),batch);
			float border = 1.0-smoothstep(4.52,5.01,line);
			float edge_soil = smoothstep(6.02,7.3,line+drift.x*0.77);
			vec3 walk = texture(paving,slab_uv).rgb*tint*(1.08-0.56*seams+0.10*drift.y);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
			// Outer terrain shares a sampler budget with the coast, grass,
			// live lamps and weather. Keep the base paving scan on OpenGL.
			vec3 brush=broom_marks(p,dx,dy);
			walk*=concrete_tone(brush,wetness);
#endif
			walk *= vec3(1.0,0.99,0.98)*(1.0-0.23*edge_soil);
			walk *= 1.0+0.21*border-0.33*(1.0-smoothstep(0.006,0.029+width,abs(line-4.69)))*(1.0-smoothstep(14.0,39.0,dist));
			ground = mix(ground,walk,sand_end);
			bump = mix(bump,texture(paving_norm,slab_uv).rgb,sand_end);
		}
		if (turf > 0.0 && paved < 1.0) {
			float trail = 1.0-smoothstep(4.39,5.94,min(ring,line));
			vec3 blades;
			vec3 park = lawn_cover(grass,grass_norm,p,drift,trail,blades);
			ground = mix(ground,park,turf);
			bump = mix(bump,blades,turf);
			scan *= 1.0-turf;
		}
		float along=axis.x<axis.y?p.y:p.x;
		if (bend<straight_line) along=t*length(route.yw);
		float clear=smoothstep(4.5,5.5,crossing)*smoothstep(4.5,5.5,ring);
		vec2 pixel_axes = abs(dx) + abs(dy);
		if (axis.x >= axis.y) pixel_axes = pixel_axes.yx;
		float ring_pixel = fwidth(shore);
		float marks = 0.0;
		float continuous = 0.0;
		float edge = 0.0;
		float stripe = 0.0;
		if (paved > 0.0) {
			if (bend < straight_line) {
				marks = paint_band(bend - 0.14, 0.062, width);
			} else {
				marks = paint_band(line, 0.063, pixel_axes.x) * paint_repeat(along / 5.75, 2.56 / 5.75, pixel_axes.y / 5.75);
				marks *= smoothstep(6.59, 6.90, crossing);
			}
			marks *= clear * avenue;
			continuous = paint_band(ring - 0.13, 0.064, ring_pixel) * smoothstep(4.6, 5.2, line);
			float edge_pixel = boulevard >= 0.1 ? ring_pixel : width;
			edge = paint_band(across - 4.03, 0.065, edge_pixel) * max(clear, smoothstep(4.6, 5.5, line));
			stripe = paint_band(crossing - 5.97, 0.615, pixel_axes.y) * paint_repeat(line * 1.25, 0.48, pixel_axes.x * 1.25);
			stripe *= paint_band(line, 3.85, pixel_axes.x) * smoothstep(6.2, 9.4, bend);
		}
		if (riverside) edge = riverside_lines(p,axis,pocket,width,edge);
		vec3 road_scan;
		// The coastal road height field has a much smaller range than
		// downtown asphalt. Limit the apparent offset to avoid terracing.
		vec2 road_uv = terrain_scan(0.0,(p+drift)*0.32,dx*0.32,dy*0.32,slope,
			vec3(0.810,0.790,0.469),vec3(1.68,2.58,15.0),
			paved > 0.0 ? 0.0026 : 0.0,road_scan);
		scan = mix(scan,road_scan,paved);
		vec3 asphalt=textureGrad(road,road_uv,dx*0.32,dy*0.32).rgb;
		float noise=texture(road,p*0.08-drift*0.22).r;
		float rubber = 0.0;
		// Uneven resurfacing, abraded paint and polished wheel tracks
		// follow the road curvature, even on the coastal loop.
		float wear = 1.0 - smoothstep(15.0,65.0,dist);
		vec2 gravel_uv = cross_grain(p)*0.21 - 0.37*drift;
		vec3 gravel_bump = unrotate_grain(texture(paving_norm,gravel_uv).rgb);
		float stone = gravel_bump.r-0.5;
		float tar = texture(paving,gravel_uv).g;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		// These two samples drive paint wear and tyre masks calibrated
		// against the original photographs. Keep the road colour linear.
		noise = sqrt(noise);
		tar = sqrt(tar);
#endif
		float grit = (noise+tar-0.67) * 0.5;
		float dust = smoothstep(3.48,4.52,across+grit*0.54);
		float bleach = smoothstep(0.11,0.89,mineral_field(p*0.036)+0.42*drift.x+grit*0.41);
		asphalt *= mix(vec3(0.73,0.89,1.08),vec3(1.18,1.17,1.13),bleach);
		// The same lane masks follow the ring road with a closed length
		// coordinate. The inland grid has 46 m blocks, plus two main axes.
		vec3 wear_detail = vec3(0.);
		float polish = 0.0;
		float sealed = 0.0;
		float printed = 0.;
		vec3 faults = vec3(0.);
		vec4 stones = vec4(0.);
		if (paved>0.0 && dist<186.0) {
			float straight = clear;
			float cross_at = axis.x<axis.y ? p.x : p.y;
			float lane_offset = abs(cross_at)<11.5 ? cross_at : mod(cross_at,46.0)-23.0;
			vec2 street_at = vec2(lane_offset,along+23.0);
			if (bend<straight_line) street_at.x=offset;
			float seed_offset = floor((cross_at+0.1)/46.0)*1.3;
			if (boulevard>0.0) {
				street_at = vec2(shore-39.0,atan(p.y,p.x+0.0001)*732.11274);
				straight = smoothstep(3.94,5.13,line);
				seed_offset = 25.73;
			}
			float age = mineral_hash(vec2(floor(street_at.y/46.0),seed_offset));
			float pixel = max(length(dx),length(dy));
			float near_mask = 1.0-smoothstep(0.03,0.171,pixel);
			vec3 wheels = wheel_wear(street_at,stone,near_mask);
			vec3 repair = patch_course(street_at,46.0,age,grit+3.4*stone,pixel);
			straight *= 1.0-smoothstep(105.0,184.0,dist);
			float patch_fill = repair.x*straight;
			printed = wheel_contact(street_at,pixel,age,straight)*(1.-.63*patch_fill);
			faults = surface_breaks(p,pixel)*(1.-.94*patch_fill)*(.61+.39*bleach);
			stones = road_stone(p,dx,dy);
			rubber = (wheels.x*0.71+wheels.y*0.36)*straight;
			wear_detail = bitumen_wear(street_at,pixel,straight,wheels,repair,bleach);
			rubber = clamp(rubber+.4*wear_detail.x,0.,1.15);
			float chip = mineral_field(p*1.25);
			float crack_at = abs(across-(2.92+0.64*age)+0.18*chip+0.14*stone+0.28*drift.x);
			float fracture = (1.0-smoothstep(0.006,0.031,crack_at))*near_mask*step(0.48,age);
			fracture *= smoothstep(0.21,0.73,drift.y+chip)*(1.0-repair.x);
			sealed = straight*(repair.y+fracture);
			asphalt *= 1.0+0.07*wheels.z*straight-0.19*repair.x*straight-0.33*sealed+0.06*repair.z;
			polish = 0.069*sealed + 0.053*repair.x*straight;
		}
		asphalt *= 0.89+grit*0.52-rubber*(0.22+grit*0.38);
		asphalt += (asphalt-textureLod(road,road_uv,6.0).rgb*0.87)*wear*0.76;
		asphalt += art_color(vec3(0.13,0.094,0.071))*dust;
		vec4 fines=road_fines(p,max(length(dx),length(dy)),dust)*paved;
		vec3 bed=pavement_grain(p,dx,dy);
		vec3 stress=pavement_stress(p,dx,dy);
		vec2 wear_field=stress.xy*(1.-.83*sealed);
		asphalt*=1.+.71*fines.z*(1.-.57*sealed)+.37*bed.r-.33*bed.g;
		asphalt*=1.-.72*wear_field.x-.15*wear_field.y+.29*(stress.b-.5);
		asphalt*=1.+.29*wear_detail.z-.28*wear_detail.x-.37*wear_detail.y;
		asphalt *= 1.+(.94*stones.z+.116*stones.w)*(1.-.51*rubber);
		asphalt *= max(.16,1.-dot(faults,vec3(.79,.55,.68))-.29*printed);
		polish += .13*faults.z+.048*printed+.073*stones.w;
		float depth = broken_height(faults)+.0026*sealed-.0014*printed;
		vec2 road_slope=planar_slope(dx,dy,depth+bed.b*.00106-bed.g*.00092-.0038*wear_field.x-.00171*wear_field.y-.0025*wear_detail.y+.0012*wear_detail.z);
		fines.xy+=.78*stones.xy+vec2(-road_slope.x,road_slope.y)*.41;
		float worn = clamp(fines.w+(0.09+0.24*bleach+0.77*stone+grit*0.44+0.55*sealed)*wear,0.0,0.93);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec4 grit_detail=aggregate_grit(p,dx,dy)*paved*(1.-.66*sealed-.23*rubber);
		asphalt*=1.+clamp(1.52*grit_detail.z-.18*grit_detail.w,-.58,.86);
		worn=min(.97,worn+.62*grit_detail.w);
		fines.xy+=.71*grit_detail.xy;
#endif
		worn=mix(worn,1.,clamp(dot(faults,vec3(.98,.78,.86))+.36*bed.g+.88*wear_field.x+.18*wear_field.y,.0,1.));
		asphalt=mix(asphalt,art_color(vec3(0.98,0.72,0.25)),max(marks,continuous)*(0.85-worn*0.85));
		asphalt=mix(asphalt,art_color(vec3(0.97,0.93,0.83)),max(edge,stripe*clear)*(0.78-worn*0.78));
		// Paired amber reflectors outside the double lines, clear of turnouts.
		float stud=0.0;
		if (bend<straight_line && width<0.14) {
			vec2 casing=abs(vec2(bend-0.31,mod(along+3.0,6.0)-3.0));
			float cut=max(casing.x,casing.y*0.75);
			float base=(1.0-smoothstep(0.063,0.076+width,cut))*clear*(1.0-smoothstep(0.06,0.14,width));
			stud=(1.0-smoothstep(0.032,0.045+width,cut))*base;
			asphalt=mix(asphalt,art_color(vec3(0.17,0.134,0.118)),base);
			asphalt=mix(asphalt,art_color(vec3(1.0,0.74,0.14)),stud);
			light+=art_color(vec3(1.0,0.51,0.048))*stud*(night ? 0.72 : 0.16);
		}
		reflectance = mix(0.5,wet ? 0.36 : 0.26,paved);
		gloss = mix(gloss,mix(0.24,clamp(0.83-0.07*rubber+0.23*grit+.14*bed.g-.1*bed.r-polish,0.56,0.93),1.0-stud),paved);
		ground=mix(ground,asphalt,paved);
		vec3 road_bump = textureGrad(road_norm,road_uv,dx*0.32,dy*0.32).rgb;
		road_bump.xy += fines.xy + (gravel_bump.xy-0.5)*(0.18+0.44*bleach+0.25*dust);
		road_bump.xy = mix(road_bump.xy,vec2(0.5),0.22*rubber+0.51*sealed);
		bump=mix(bump,road_bump,paved);
		float rain=wetness*paved;
		if(court) {
			court_surface(floor(tree.w),p,drift,max(length(dx),length(dy)),dist,stone,grit,asphalt,road_bump,ground,bump,scan,gloss);
			rain=.83*wetness;
		}
		if(rain>.003) {
			float pixel = max(length(dx),length(dy));
			vec3 road_up = normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
			float pond = standing_water(p,drift,rubber,dust,stone,pixel);
			pond = pooled_rain(pond,faults,stones,sealed);
			pond *= smoothstep(.025,.592,wetness)*smoothstep(0.974,1.0,road_up.y)*(court?.75:paved);
			vec3 crest = water_rings(p,pixel,pond);
			scan *= (1.0-0.45*rain)*(1.0-pond);
			ground *= mix(1.,.76,rain)-0.33*pond;
			gloss = mix(mix(gloss,0.42+0.23*noise,rain),0.115,pond);
			if(gas_rt && dist<168.0) {
				light+=mirror_road(world,eye,road_up,bump.xy-0.5,crest,pond)*rain*(1.0-smoothstep(103.0,168.0,dist));
			}
			light += art_color(vec3(0.30,0.39,0.51))*crest.z*0.66;
			bump=mix(bump, vec3(0.5+crest.xy*0.023,1.0),pond);
		}
		if(dist<245.0){
			vec4 box=texelFetch(gas_grid,tile,0);
			if(box.w>box.y){
				float gap=length(max(abs(p-(box.xy+box.zw)*0.5)-(box.zw-box.xy)*0.5,vec2(0.0)));
				ground*=0.49+0.51*smoothstep(0.0,1.2,gap);
				if(court && fract(tree.w)>.02){
					float tag=round(fract(tree.w)*64.);
					float face=mod(tag,4.);
					vec2 f=face<.5?vec2(0.,1.):(face<1.5?vec2(1.,0.):(face<2.5?vec2(0.,-1.):vec2(-1.,0.)));
					vec2 d=p-.5*(box.xy+box.zw);
					vec2 yard=vec2(dot(d,vec2(f.y,-f.x)),dot(d,f)-dot(abs(f),box.zw-box.xy)*.5-.062);
					// Weep line under the roof edge. Reduce the sheen where
					// the threshold and rubber bumpers intercept the rain.
					float porch=1.-smoothstep(2.41,2.73,abs(yard.x+.82));
					float line=porch*(1.-smoothstep(.021,.122,abs(yard.y-1.12-.06*(stone-.5))));
					float covered=porch*(1.-smoothstep(.16,1.36,yard.y));
					ground*=1.-.36*covered-.23*line*(.33+rain);
					gloss=mix(gloss,.78,covered*.55);
					if(tag>=8.){
						bool refuse=tag<12.;
						vec2 key=refuse?vec2(-4.485,.883):vec2(-1.78,.964);
						vec2 hw=refuse?vec2(.835,.451):vec2(.65,.465);
						float sd=length(max(vec2(0.),abs(yard-key)-hw));
						ground*=.32+.68*smoothstep(.0,.317,sd);
						light*=.19+.81*smoothstep(.0,.163,sd);
					}
				}
			}
			if(tree.z>0.0){
				vec2 rel=(p-tree.xy)/tree.z;
				ground*=0.48+0.52*smoothstep(0.01,0.76,length(rel));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
				vec2 shadow=rel+gas_sun.xz*3.3;
				float lobes=1.58+0.42*sin(10.0*atan(shadow.y,shadow.x+0.0001)+TIME*0.24);
				float crown=1.0-smoothstep(0.46,1.25,length(shadow)/lobes);
				float trunk=length(rel+gas_sun.xz*clamp(dot(-rel,gas_sun.xz)/max(0.05,dot(gas_sun.xz,gas_sun.xz)),0.0,3.3));
				ground*=1.0-max(0.34*crown,0.35*(1.0-smoothstep(0.10,0.23,trunk)))*gas_sun.w;
#endif
			}
			if(gas_rt && gas_sun.w>0.1){
				float blocked=query_city(world+vec3(0.0,0.09,0.0),gas_sun.xyz,0.0,true).r;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
				blocked*=smoothstep(108.0,151.0,dist);
#endif
				ground*=mix(vec3(1.0),vec3(0.46,0.57,0.73),blocked*gas_sun.w*(1.0-smoothstep(166.0,243.0,dist)));
			}
		}
	}
	NORMAL_MAP=bump;
	SPECULAR=reflectance;
	NORMAL_MAP_DEPTH=0.78;
	ROUGHNESS=clamp(gloss+scan.g-0.19*scan.b,0.10,0.99);
	AO=1.0+min(0.0,scan.r);
	ALBEDO=ground*(1.0+0.56*scan.r+0.31*scan.b);
	EMISSION=light;
}
