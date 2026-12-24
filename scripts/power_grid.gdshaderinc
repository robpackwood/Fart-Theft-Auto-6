#ifndef GAS_CITY_SUPPLY
#define GAS_CITY_SUPPLY
// X selects the blackout sequence, Y the deli, Z the street lamps
// and W the advancing front of power through the office districts.
global uniform vec4 gas_city_power;
float city_supply(vec3 p){
	if(gas_city_power.x<.5)return 1.;
	vec2 block=floor(p.xz/23.)*23.+11.5;
	float time=gas_city_power.w;
	float dist=length((block-vec2(103.5,126.5))*vec2(.963,1.));
	float rank=clamp(.029+dist*.00154+.014*floor(max(.0,p.y)/4.),.048,.938);
	float power=smoothstep(rank-.028,rank+.028,time);
	if(max(abs(block.x-103.5),abs(block.y-126.5))<11. && p.y<7.4){
		power=max(power,gas_city_power.y);
	}
	return power;
}
float lamp_supply(vec2 p){
	if(gas_city_power.x<.5)return 1.;
	float line=clamp(.089+(139.-p.x)*.00372+abs(p.y)*.0021,.05,.93);
	return smoothstep(line-.04,line+.033,gas_city_power.z);
}
#endif
