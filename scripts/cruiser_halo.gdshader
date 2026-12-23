shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://scripts/palette.gdshaderinc"

global uniform vec4 gas_sun;
uniform float pulse;
varying flat vec3 energy;

void vertex() {
	vec3 lamp = MODEL_MATRIX[3].xyz + MODEL_MATRIX[0].xyz*pulse*.337;
	vec3 ray = CAMERA_POSITION_WORLD-lamp;
	float d = length(ray);
	// A short bias clears the curved lens but keeps the flare behind
	// cars, railings and the car's roof when seen from below.
	lamp += ray*(min(.21,d*.29)/max(d,.001));
	vec4 view = VIEW_MATRIX*vec4(lamp,1.);
	float scale = 1.+.006*min(90.,d);
	view.xy += VERTEX.xy*scale;
	POSITION = PROJECTION_MATRIX*view;
	vec3 tint = pulse<0.?vec3(1.,.139,.083):vec3(.12,.52,1.);
	energy = art_color(tint)*abs(pulse)*mix(1.,.45,gas_sun.w)*smoothstep(.45,1.,d);
}

void fragment() {
	vec2 p = UV*2.-1.;
	float hot = exp(-dot(p,p*vec2(21.,9.)));
	float beam = exp(-dot(p,p*vec2(4.8,207.)));
	float soft = pow(max(0.,1.-length(p)),2.);
	ALBEDO = energy;
	ALPHA = .38*hot+.26*beam+.21*soft;
}
