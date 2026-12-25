#include "res://scripts/rain_contact.gdshaderinc"
uniform float wetness=0.;

float standing_water(vec2 at_m, vec2 warp, float track, float verge, float chips, float footprint) {
	return basin_water(at_m,warp,track,verge,chips,footprint,wetness);
}

vec3 mirror_road(vec3 at_m, vec3 incident, vec3 plane_up, vec2 stones, vec3 waves, float coverage) {
	// A thin film scatters the reflections. Deep patches reflect the same
	// off-camera windows as the car paint, perturbed at moving wave crests.
	vec2 slope_at = stones*mix(0.53,0.041,coverage)+waves.xy*0.046;
	vec3 water_up = normalize(plane_up+vec3(slope_at.x,0.0,slope_at.y));
	vec3 reflected_ray = reflect(incident,water_up);
	float view_angle = 1.0-clamp(dot(-incident,water_up),0.0,1.0);
	float fresnel = 0.16 + 0.79*pow(view_angle,4.5);
	vec3 bounce = trace_city(at_m+plane_up*0.072,reflected_ray,mix(0.33,0.055,coverage));
	float water_glint = 0.31+fresnel*0.67;
	float film_glint = 0.055+fresnel*0.138;
	float spec = mix(film_glint,water_glint,coverage);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// In linear space leave room for screen-space reflections at the surface.
	// Reduce the proxy on smooth near water where the car and
	// pedestrian reflections are resolved. Retain it at grazing angles.
	spec *= mix(.48,.76,smoothstep(.32,.92,view_angle));
	bounce *= mix(vec3(.88,.935,1.),vec3(1.),coverage);
#endif
	return bounce*spec;
}

// Sidewalks and thermoplastic share the road's wave field and traced
// skyline. Only pay for a reflection where an actual pool can hold it.
vec3 film_light(vec3 world,vec3 incident,vec2 relief,vec3 waves,float pool){
	vec3 shine=art_color(vec3(.30,.39,.51))*waves.z*.61;
	if(gas_rt && pool>.11){
		float visibility=smoothstep(.11,.65,pool);
		shine+=mirror_road(world,incident,vec3(0.,1.,0.),relief,waves,pool)*visibility;
	}
	if(gas_city_power.x>.5)shine*=mix(.051,1.48,lamp_supply(world.xz));
	return shine;
}
