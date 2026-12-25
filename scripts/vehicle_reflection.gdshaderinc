// A small virtual city reflected in the lacquer and glass. World-space bearings
// keep buildings fixed as the driver turns. Translation supplies parallax.
#include "res://scripts/palette.gdshaderinc"
#define REFLECT_SHOPS
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/block_light.gdshaderinc"
#include "res://scripts/traffic_reflection.gdshaderinc"
uniform vec4 sky_color : source_color = vec4(0.20, 0.51, 0.81, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.71, 0.86, 0.96, 1.0);
uniform bool night = false;
uniform vec4 sun_tint : source_color = vec4(1.0);
uniform float sun_strength = 0.0;

vec3 virtual_avenue(vec3 ray, vec3 world, float blur) {
	if (gas_rt) { return trace_city(world + ray*0.04, normalize(ray), blur); }
	float az = atan(ray.x, ray.z + 0.0001);
	float x = az * (24.0 / TAU) + dot(vec2(ray.z,-ray.x),world.xz) * 0.067;
	float id = mod(floor(x), 24.0);
	float h = fract(sin(45.0 + id * 51.73) * 4878.6);
	float u = fract(x);
	float roof = 0.22 + 0.48 * h;
	float feather = blur + clamp(length(fwidth(ray)),0.006,0.09);
	float wall = smoothstep(0.04, 0.11 + feather, min(u,1.0-u));
	wall *= smoothstep(-0.075,0.03,ray.y) * (1.0 - smoothstep(roof-feather,roof+feather,ray.y));
	float road = smoothstep(-0.22,0.025,ray.y);
	vec3 sky = mix(horizon_color.rgb,sky_color.rgb,smoothstep(0.13,0.98,ray.y));
	// The same key light as the street, broadened by the polish of the coat.
	float align_sun = max(0.0,dot(gas_sun.xyz,ray));
	float halo = pow(align_sun,22.0) * 0.39 + pow(align_sun,13.0/blur)*1.4;
	sky += sun_tint.rgb*halo*sun_strength;
#ifndef FROSTED_COAT
	sky+=reflected_strike(ray,blur);
#endif
	float haze = smoothstep(0.70,1.0,sin(13.4*ray.z+ray.x*8.1)*0.45+0.54+0.20*sin(ray.y*40.5+ray.x*21.4));
	sky = mix(sky, horizon_color.rgb+0.22*sun_tint.rgb, 0.29*haze*sun_strength);
	vec3 reflection = mix(art_color(vec3(0.034,0.046,0.075)),sky,road);
	vec3 tower = mix(art_color(vec3(0.035,0.061,0.14)),art_color(vec3(0.22,0.35,0.49)),h * step(0.4,u));
	float cornice = 1.0 - smoothstep(0.011,0.02 + feather,abs(ray.y - roof + 0.052));
	float lights = 1.0 - smoothstep(0.006,0.02 + feather,abs(ray.y - 0.097));
	tower += (cornice + lights) * mix(vec3(1.0,0.39,0.22),vec3(0.14,0.84,0.97),step(0.56,h)) * (night ? 0.86 : 0.38);
	vec2 windows = vec2(u*5.0,ray.y*19.0);
	vec2 pane = abs(fract(windows)-0.5);
	float resolved = 1.0 - smoothstep(0.21,0.84,length(fwidth(windows)));
	if (night) {
		float occupied = step(0.58,fract(sin(dot(floor(windows),vec2(17.5,38.1))+id)*407.1));
		tower += vec3(0.8,0.47,0.21) * occupied * (1.0 - smoothstep(0.17,0.38,max(pane.x,pane.y))) *
			resolved;
	} else {
		float glazing = 1.0-smoothstep(0.27,0.47,max(pane.x,pane.y));
		float ledge = smoothstep(0.31,0.50,pane.y);
		vec3 mirrored = mix(tower,sky_color.rgb,0.46)*mix(0.58,1.16,h);
		tower = mix(tower,mirrored,glazing * resolved);
		tower += sun_tint.rgb*(0.09+0.21*h)*ledge*resolved*sun_strength;
	}
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Retain a faint off-screen horizon behind the engine's environment
	// lighting and glossy screen-space reflections.
	return mix(reflection,tower,wall) * 0.48;
#else
	return mix(reflection,tower,wall);
#endif
}

vec3 avenue(vec3 ray, vec3 world, float blur) {
	vec3 street=virtual_avenue(ray,world,blur);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// The Puff Street probe is a fallback for the cheaper non-traced view.
	float range=1.-smoothstep(87.,171.,max(abs(world.x),abs(world.z)));
	float focus=1.-smoothstep(.041,.11,blur);
	float fade=range*focus*(1.-smoothstep(.389,.811,abs(ray.y)));
	vec3 direction=normalize(ray+vec3(sin(world.x*.127),.0,sin(world.z*.127))*.265);
	float pixel=max(length(dFdx(direction)),length(dFdy(direction)));
	if(!gas_rt && fade>.002){
		vec3 block=reflected_block(direction,pixel,blur*.52,gas_sun.w);
		street=mix(street,block*.42,fade*.584);
	}
#endif
	if(gas_rt && traffic_ready && blur<.113)return reflected_vehicles(street,normalize(ray),world,blur);
	return street;
}
