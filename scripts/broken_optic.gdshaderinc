// One circuit per vehicle corner. The clear reverse bulb lives in the
// front material on some models, so determine its end in chassis space.
uniform vec4 lamp_power = vec4(1.);

float bulb_power(vec3 point) {
	if(abs(point.z)<1.16*chassis_ratio)return 1.; // mirror repeater
	vec2 pair=point.z<.0?lamp_power.xy:lamp_power.zw;
	return point.x<.0?pair.x:pair.y;
}

// Score the lens, uncover the dark housing and catch light on facets of
// the broken cover. The glazing is evaluated before collision displacement.
vec4 broken_optic(vec3 p, float power, float pixel) {
	vec4 hit=nearest_hit(p);
	float damage=1.-power;
	float rear=step(.0,p.z);
	float offset=fract(body_finish.y*211.+rear*.61+sign(p.x)*.217);
	vec2 centre=vec2(.626+.077*offset,.68+.093*rear+.043*offset);
	vec2 xy=vec2(abs(p.x),p.y)-centre;
	xy.x+=.42*(abs(p.z)-chassis_ratio*2.19);
	float distance_hit=length(vec3(xy,.25*(abs(p.z)-chassis_ratio*2.21)));
	float mark=1.-smoothstep(.039,.253,distance_hit);
	float age=max(damage,smoothstep(.18,.81,hit.w)*(1.-smoothstep(.283,.764,distance(p,hit.xyz))));
	vec2 facets=floor((xy+offset)*vec2(87.,62.)+sin(xy.yx*70.)*.77);
	float cell=fract(sin(dot(facets,vec2(49.753,57.151)))*2014.);
	float resolved=1.-smoothstep(.0015,.008,pixel);
	float crack=splinters(xy*2.44,age,pixel*2.44);
	float fracture=clamp(crack*age+.41*step(.88,cell)*resolved*age*mark,.0,1.);
	float voids=smoothstep(.578,.917,damage)*mark*mix(.57,smoothstep(.18,.51,cell),resolved);
	float glare=(.67+.33*offset)*fracture*(1.-voids);
	return vec4(damage,glare,voids,.27*age*mark);
}
