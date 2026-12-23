#include "res://scripts/road_contact.gdshaderinc"

// In lane space the drag follows traffic. A single Cycles tile holds rubber,
// fine splits and exposed chips. Use an explicit footprint at junctions
// where the lane coordinate abruptly changes direction.
vec3 bitumen_wear(vec2 lane_at, float pixel, float traffic, vec3 wheel, vec3 repair, float age) {
	float fade = traffic*(1.0-smoothstep(.012,.062,pixel));
	if (fade<=0.0) return vec3(0.0);
	vec2 uv = lane_at*vec2(.211,.183);
	uv.x += sin(lane_at.y*.82)*.012;
	float lod = log2(max(1.0,pixel*.211*float(textureSize(bitumen_field,0).x)));
	vec3 field = textureLod(bitumen_field,vec3(uv,0.),lod).rgb;
	float drag = (field.r-.39)*wheel.y*(1.-.72*repair.x);
	float split = smoothstep(.35,.88,field.g)*(1.-repair.x)*(.22+.78*age);
	float chip = (field.b-.28)*(.24+.56*wheel.z+.83*repair.z+repair.y);
	return vec3(drag,split,chip)*fade;
}

// Road coordinates are in metres, laterally from the centre stripe and
// lengthwise along an avenue. Fade these details across intersections.
// Return rubber buildup, a polished strip, and light dirt either side.
vec3 wheel_wear(vec2 road_at, float texture_noise, float close_up) {
	float lane = sign(road_at.x);
	float path = road_at.y+lane*37.71;
	float wander = mineral_field(vec2(path*0.063,46.0+lane))-0.5;
	float lateral = abs(road_at.x)-2.09+wander*0.31;
	float rut = abs(lateral)-0.815;
	float polished = 1.0-smoothstep(0.093,0.47,abs(rut));
	float track = 1.0-smoothstep(0.028,0.22,abs(rut));
	float side = sign(lateral);
	float streaks = mineral_field(vec2(lateral*38.0,path*0.42));
	float bands = mineral_field(vec2(side*4.53,path*0.18));
	float grit = mix(0.5,streaks+0.32*texture_noise,close_up);
	float transferred = track*(0.23+0.52*bands+0.37*grit);
	float grit_bank = smoothstep(0.21,0.41,rut)*(1.0-smoothstep(0.44,0.69,rut));
	return vec3(transferred,polished,grit_bank*(0.51+0.49*bands));
}

// Differentiating a lane coordinate across a junction or a wrap would
// smear the detail across an entire pixel quad. Use the street plane for
// anisotropic samples, or an explicit footprint for each lane-space stamp.
vec4 road_stone(vec2 p, vec2 dx, vec2 dy) {
	float fade = 1.-smoothstep(.004,.023,max(length(dx),length(dy)));
	if (fade<=0.) return vec4(0.);
	vec4 sample_bed = textureGrad(bitumen_field,vec3(p/1.04,1.),dx/1.04,dy/1.04);
	return (sample_bed-vec4(.5,.5,.433,.258))*fade;
}

// World-space faults continue through junctions and under road paint.
// Mirror and rotate smooth-edged plates on a larger, offset grid.
// x is an opened seam, y the fatigue web, z the poured repair.
vec3 surface_breaks(vec2 p, float pixel) {
	float fade = 1.-smoothstep(.035,.136,pixel);
	if (fade<=0.) return vec3(0.);
	vec2 q = p/5.66+vec2(.278,.149);
	float seed = mineral_hash(floor(q)+31.87);
	vec2 uv = fract(q);
	if (seed>.5) uv = uv.yx;
	if (fract(seed*7.14)>.5) uv.x = 1.-uv.x;
	vec2 border = min(uv,1.-uv);
	fade *= smoothstep(.011,.052,min(border.x,border.y));
	float lod = log2(max(1.,pixel*271.38));
	vec4 cuts = textureLod(bitumen_field,vec3(uv,2.),lod);
	float split = mix(cuts.r,cuts.b,step(.5,fract(seed*9.15)));
	float web = cuts.g*smoothstep(.28,.84,fract(seed*5.19));
	float repair = smoothstep(.68,.773,fract(seed*13.813));
	return vec3(split*(1.-repair),web,cuts.a*repair)*fade;
}

// Heights in metres. Open splits hold rain while a bead
// of bitumen and the crowns of larger stones sit above the waterline.
float broken_height(vec3 faults) {
	return dot(faults,vec3(-.0062,-.0033,.0021));
}

float pooled_rain(float level, vec3 faults, vec4 chips, float lip) {
	float depression = -.24*chips.w - 86.*broken_height(faults) - .25*lip;
	return clamp(level+4.*level*(1.-level)*depression,0.,1.);
}

// Model each worker's milling boundary, ribbon of bitumen and loose
// oxidised lip. The four outlines have empty gutters on every side.
vec3 patch_course(vec2 road_at, float length_m, float seed, float breakup, float pixel) {
	float side = sign(road_at.x);
	float place = fract(seed*4.733+side*.313);
	if (place<.59) return vec3(0.);
	float stretch = fract(seed*18.3+side*.58);
	float center = mix(.385,.615,place)*length_m;
	float half_length = length_m*mix(.047,.147,stretch);
	float half_width = .379+.749*fract(seed*7.183);
	float y = mod(road_at.y,length_m)-center;
	float x = abs(road_at.x)-mix(1.47,2.85,fract(seed*47.13))-y*(place-.5)*.034;
	vec2 cell = vec2(mod(floor(stretch*9.),2.),floor(fract(seed*5.63+side*.166)*2.));
	vec2 scale = .179/vec2(half_width,half_length);
	vec2 q = (vec2(x,y)+clamp(breakup,-1.,1.)*vec2(.009,.013))*scale;
	float margin = max(abs(q.x),abs(q.y));
	if (margin>=.246) return vec3(0.);
	q.x *= side;
	vec2 at = cell*.5+.25+q;
	float lod = clamp(log2(max(1.,pixel*1536.*scale.x)),0.,5.);
	vec4 bed = textureLod(bitumen_field, vec3(at,3.),lod);
	float edge = 1.-smoothstep(.035,.18,pixel);
	return vec3(bed.r,bed.g*edge,(bed.b+max(.5-bed.a,0.))*edge)*(1.-smoothstep(.212,.246,margin));
}

// Tire pressure follows the existing pair of worn paths. Intermittent
// transfers darken the rubber blocks. Their grooves retain lighter dust.
float wheel_contact(vec2 road_at, float pixel, float seed, float travel) {
	if (travel<=0. || pixel>.067) return 0.;
	float sign_x = sign(road_at.x);
	float path = road_at.y+sign_x*37.71;
	float wander = mineral_field(vec2(path*.063,46.+sign_x))-.5;
	float lateral = abs(road_at.x)-2.09+wander*.31;
	float off = abs(lateral)-.815;
	float tread = (1.-smoothstep(.076,.135+min(.041,pixel),abs(off)))*travel;
	if (tread<=.001) return 0.;
	float batch = floor(fract(seed*7.22+sign_x*.291)*4.);
	float stamp = contact_print(off,path*sign_x,batch,pixel);
	float transfer = smoothstep(.338,.788,mineral_field(vec2(road_at.y*.191,seed*31.)));
	return (.237+.763*stamp)*transfer*tread*(1.-smoothstep(.019,.067,pixel));
}
