shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/road_contact.gdshaderinc"
varying flat vec3 strip;
uniform bool spray = false;
uniform float clock=0.;
varying float fade;
varying float spray_seed;

void vertex(){
	strip=vec3(length(MODEL_MATRIX[1].xyz),INSTANCE_CUSTOM.yz);
	float age=max(0.,clock-INSTANCE_CUSTOM.x);
	spray_seed=mod(dot(MODEL_MATRIX[3].xz,vec2(17.1,9.7)),64.);
	if(spray){
		float strength=INSTANCE_CUSTOM.w;
		float launch=1.35+1.82*strength;
		float f=age*4.905/launch;
		fade=.72*strength*max(0.,1.-f*f);
		vec2 drift=INSTANCE_CUSTOM.yz*(1.6+2.4*strength)*age;
		vec3 delta=vec3(drift.x,age*(launch-4.905*age),drift.y);
		vec2 size=vec2(.30,.15)+strength*f*vec2(1.,.66);
		VERTEX=fade<=0.?vec3(0.):delta+mat3(INV_VIEW_MATRIX)*vec3(VERTEX.xy*size,0.);
	}else{
		fade=1.-smoothstep(10.,13.,age);
		if(fade<=0.)VERTEX=vec3(0.);
	}
}

float grain_at(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	if (spray) {
		vec2 fan = vec2((UV.x - 0.5) / mix(0.36, 1.0, 1.0 - UV.y), UV.y);
		float plume = (1.0 - smoothstep(0.10, 0.49, abs(fan.x))) *
			smoothstep(0.03, 0.26, fan.y) * (1.0 - smoothstep(0.61, 0.97, fan.y));
		vec2 cells = UV * vec2(22.0, 15.0);
		float seed = grain_at(floor(cells) + spray_seed);
		vec2 at = fract(cells) - vec2(0.5 + (seed - 0.5) * 0.39, 0.5);
		float drop = (1.0 - smoothstep(0.08, 0.24, length(at * vec2(1.0, 0.69)))) * step(0.64, seed);
		ALBEDO = art_color(mix(vec3(0.43, 0.56, 0.63), vec3(0.80, 0.90, 0.94), drop));
		ALPHA = plume * fade * (0.31 + drop * 0.59);
	} else {
		vec2 at = vec2((UV.x-.5)*.23,(.5-UV.y)*strip.x+strip.y);
		float pixel = max(length(dFdx(at)),length(dFdy(at)));
		float pressure = contact_print(at.x,at.y,strip.z,pixel);
		float edge = (1.-smoothstep(.67,1.,p.x))*smoothstep(0.,.154,(1.-p.y)*strip.x*.5);
		float grit = mix(grain_at(floor(at*157.)),.5,smoothstep(.002,.014,pixel));
		ALBEDO = art_color(vec3(0.061, 0.053, 0.048));
		ALPHA = edge * fade * (.26 + pressure*.59 + grit*.19);
	}
}
