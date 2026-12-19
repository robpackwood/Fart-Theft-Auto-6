shader_type spatial;
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
uniform bool night = false;
uniform bool wet = false;
varying vec3 world;
varying flat float channel;
varying flat float phase;
varying flat vec3 dye;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	dye = art_color(COLOR.rgb);
	channel = UV2.x;
	phase = INSTANCE_CUSTOM.r;
}

void fragment() {
	vec2 coord = vec2(world.x+world.z,world.y+0.37*world.x);
	float grit = texture(grain,coord*3.4).r;
	float patina = (grit-0.4)*0.33;
	float splash = 1.0-smoothstep(0.18,0.63,world.y);
	ALBEDO = dye*(1.0+patina-0.37*splash);
	ROUGHNESS = (wet ? 0.27 : 0.57)+patina;
	METALLIC = 0.30;
	if (channel > 0.5 && channel < 3.5) {
		vec2 p = UV*2.0-1.0;
		float r = length(p);
		float blur = clamp(fwidth(r),0.01,0.6);
		float disc = 1.0-smoothstep(0.87-blur*0.5,0.87+blur*0.5,r);
		float rim = (1.0-smoothstep(0.94,1.0,r))*smoothstep(0.87,0.92,r);
		vec2 cells = p*6.0;
		cells.x += mod(floor(cells.y),2.0)*0.5;
		float bead = 1.0-smoothstep(0.17,0.45,length(fract(cells)-0.5));
		bead = mix(bead,0.34,smoothstep(0.02,0.14,blur));
		float on = 1.0-step(0.5,abs(channel-phase-1.0));
		ALBEDO = mix(art_color(vec3(0.078))+0.12*rim,dye*(0.17+0.38*bead),disc);
		EMISSION = dye*on*disc*(0.70+1.8*bead)*(1.0-0.24*r*r);
		ROUGHNESS = 0.22+0.26*rim;
		METALLIC = 0.11;
	} else if (channel > 3.5 && channel < 4.5) {
		ALBEDO = art_color(phase < 0.5 ? vec3(0.61,0.95,0.76) : vec3(1.0,0.57,0.44));
		EMISSION = ALBEDO*(night ? 0.65 : 0.0);
	} else if (channel > 4.5 && channel < 5.5) {
		EMISSION = dye*(night ? 2.3 : 0.0);
	} else if (channel > 5.5) {
		ALBEDO *= 0.46;
		ROUGHNESS = 0.43;
		METALLIC = 0.05;
	}
}
#include "res://scripts/cartoon_light.gdshaderinc"
