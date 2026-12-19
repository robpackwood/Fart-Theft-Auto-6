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

// A crew cuts along a lane, sometimes joining two unequal repairs.
// Return the replacement material, sealant bead and adjacent oxidized cut.
vec3 patch_course(vec2 road_at, float length_m, float seed, float breakup, float pixel) {
	float side = sign(road_at.x);
	float place = fract(seed*4.733+side*0.313);
	float stretch = fract(seed*18.3+side*0.58);
	float center = mix(0.385,0.615,place)*length_m;
	float half_length = length_m*mix(0.041,0.147,stretch);
	float half_width = 0.29+0.81*fract(seed*7.183);
	float y = mod(road_at.y,length_m)-center;
	float x = abs(road_at.x)-mix(1.47,2.85,fract(seed*47.13))-y*(place-0.5)*0.034;
	vec2 delta = abs(vec2(x,y))-vec2(half_width,half_length);
	float inset = max(delta.x,delta.y);
	vec2 second = abs(vec2(x+0.37*half_width,y-0.78*half_length))-vec2(0.56*half_width,0.59*half_length);
	inset = min(inset,max(second.x,second.y));
	inset += breakup*0.028;
	float edge = min(0.095,0.008+pixel*0.65);
	float fill = 1.0-smoothstep(-edge,edge,inset);
	float bead = (1.0-smoothstep(0.009,edge+0.028,abs(inset)))*(1.0-smoothstep(0.02,0.17,pixel));
	float lip = (1.0-smoothstep(0.02,0.105+edge,abs(inset-0.062)))*(1.0-fill);
	return vec3(fill,bead,lip)*step(0.59,place);
}
