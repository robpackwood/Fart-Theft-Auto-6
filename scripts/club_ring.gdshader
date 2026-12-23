shader_type spatial;
render_mode cull_disabled;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D finish_duck_canvas : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D canvas:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stamp:filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec2 foot_marks;
uniform float wetness;
uniform float night;
uniform float roar;
varying vec3 at;

void vertex() {
	at = VERTEX;
	COLOR.rgb = art_color(COLOR.rgb);
}

float line(float dist, float half_width, float aa) {
	return 1. - smoothstep(half_width - aa, half_width + aa, abs(dist));
}

void fragment() {
	vec3 base = COLOR.rgb;
	float shine = 0.;
	float cloth = texture(canvas,vec2(at.x+at.z,at.y+at.z*.17)*1.94).r-.5;
	if (UV.x < .5) {
		vec2 p = at.xz;
		float r = length(p);
		float edge = max(abs(p.x),abs(p.y));
		float aa = clamp(fwidth(r), .001, .026);
		vec3 bone = art_color(vec3(.99,.90,.69));
		vec3 sun = art_color(vec3(.97,.52,.18));
		vec3 ink = art_color(vec3(.05,.118,.20));
		// Worn screen print, four lines of topstitching, and the kitchen crest.
		base = mix(base, ink, smoothstep(2.31,2.325,edge));
		base = mix(base, sun, line(edge-2.42,.026,aa) + line(edge-2.53,.011,aa));
		base = mix(base, ink, 1.-smoothstep(1.07-aa,1.07+aa,r));
		base = mix(base, sun, line(r-.993,.028,aa));
		base = mix(base, bone, line(r-1.12,.014,aa));
		float stitch = line(edge-2.372,.004,aa) * step(.4,fract(min(abs(p.x),abs(p.y))*28.));
		base = mix(base,bone,stitch*.7);
		float badge = texture(stamp, p/1.54+.5).r*step(r,.956);
		base = mix(base,bone,badge*.93);
		float yarn = texture(canvas,p*2.92).r-.5;
		float faded = texture(canvas,p*.45).g-.5;
		base *= 1. + yarn*.42 + faded*.24;
		float shade = 0.;
		for (int i=0; i<2; i++) {
			vec2 d = (p-vec2(foot_marks[i],0.))*vec2(1.,1.35);
			shade += .34*exp(-dot(d,d)*4.);
		}
		base *= 1.-min(.5,shade);
		shine = wetness*(.57+.37*faded);
		ROUGHNESS = .84-.5*shine+.11*yarn;
	} else {
		base *= 1.+cloth*.19;
		ROUGHNESS = .58-.13*wetness;
		if (UV.x > 1.5 && UV.x < 2.5) {
			METALLIC = .72;
			ROUGHNESS = .33+cloth*.17;
		} else if (UV.x > 2.5) {
			EMISSION = base*(.93+night*.89+roar*.54);
		}
	}
	ALBEDO = base;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	if(UV.x<.5){
		vec3 fibre=texture(finish_duck_canvas,at.xz*3.12).rgb;
		ALBEDO*=1.+.176*(fibre.r-.5)+.147*(fibre.g-.5)-.061*(1.-fibre.b);
		ROUGHNESS=clamp(ROUGHNESS-.26*(fibre.g-.5)+.07*(1.-fibre.b),.32,.95);
	}
#endif
	SPECULAR = .39+.18*shine;
}
