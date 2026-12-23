shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"

global uniform vec4 gas_sun;
uniform float height = 1.524;
uniform float pulse;
uniform vec3 grille;
varying flat vec3 energy;
varying vec2 footprint;
varying vec2 street;

void vertex() {
	// Use a separate virtual source for each side. As the camera swings
	// around, the reflection follows the illuminated half of the bar.
	vec3 roof = MODEL_MATRIX[3].xyz;
	float road = roof.y-height;
	vec2 lamp = roof.xz + MODEL_MATRIX[0].xz*pulse*.337;
	vec2 sight = CAMERA_POSITION_WORLD.xz-lamp;
	float d = length(sight);
	vec2 ray = sight/max(.001,d);
	vec2 side = vec2(ray.y,-ray.x);
	float eye = max(.15,CAMERA_POSITION_WORLD.y-road);
	vec2 hit = lamp+sight*(height/(eye+height));
	// At the nose the grille LEDs appear in front of the bumper.
	// Extend the rough streak to cover both mirrored sources.
	vec2 nose = lamp + MODEL_MATRIX[2].xz*grille.z;
	vec2 low = nose+(CAMERA_POSITION_WORLD.xz-nose)*(grille.y/(eye+grille.y));
	float front = smoothstep(.57,.99,-dot(ray,MODEL_MATRIX[2].xz));
	float gain = smoothstep(1.7,4.2,d)*(1.-smoothstep(25.,58.,d))*(1.-smoothstep(5.,15.,eye));
	vec3 tint = pulse<0.?vec3(1.,.127,.065):vec3(.071,.41,1.);
	energy = art_color(tint)*gain*abs(pulse)*mix(1.,.49,gas_sun.w);
	footprint = VERTEX.xz*2.;
	float depth = clamp(d*.29,1.5,6.2)*min(1.,3.1/eye);
	street = mix(hit,low,.36*front) + side*footprint.x*(.74+.009*d) + ray*footprint.y*depth;
	vec3 point = vec3(street.x,road+.036,street.y);
	POSITION = PROJECTION_MATRIX*VIEW_MATRIX*vec4(point,1.);
}

void fragment() {
	float aggregate = mineral_field(street*12.1);
	float wash = mineral_field(street*3.8);
	float wave = sin(dot(street,vec2(51.3,29.1))+TIME*6.+wash*8.);
	float crest = aggregate+.13*wave;
	vec2 p = footprint;
	p.x += (wash-.5)*.27+(crest-.5)*.2;
	float streak = exp(-dot(p,p*vec2(12.,5.7)));
	float glow = max(0.,1.-length(p));
	ALBEDO = energy;
	ALPHA = (streak*.81+glow*glow*.26)*smoothstep(.11,.81,crest);
}
