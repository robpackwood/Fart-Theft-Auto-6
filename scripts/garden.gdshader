shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://scripts/palette.gdshaderinc"

global uniform float gas_portrait_time;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D ribs : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D petal_map : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool rain;
uniform vec2 draft;
varying float height;

void vertex() {
	height = VERTEX.y;
	vec3 at = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float t = gas_portrait_time >= 0. ? gas_portrait_time : TIME;
	float wave = sin(2.05*t+at.x*1.32+at.z)+0.32*cos(3.67*t-at.x);
	// Keep each cluster anchored. Rotation of the planter shouldn't change
	// the direction of the wind, even on the far side of the street.
	vec3 air = vec3(draft.x,0.,draft.y);
	vec2 local = vec2(dot(air,normalize(MODEL_MATRIX[0].xyz)),dot(air,normalize(MODEL_MATRIX[2].xyz)));
	float gust = .064+.031*wave+.012*sin(t*3.4+at.x*2.1-at.z);
	VERTEX.xz += local*gust*pow(max(.0,height),1.81);
	// The field guide colour applies to the outer petals of each labelled bed.
	// Corner plants and the riverside groups use their own vertex paint.
	if (UV2.x > .5 && UV2.x < 1.5 && INSTANCE_CUSTOM.a > .1 && INSTANCE_CUSTOM.a < .45) {
		COLOR.rgb = mix(COLOR.rgb, INSTANCE_CUSTOM.rgb, INSTANCE_CUSTOM.a * UV.y);
	}
	COLOR.rgb = art_color(COLOR.rgb);
}

void fragment() {
	float edge = abs(UV.x - .5) * 2.;
	float deep = smoothstep(.0, .29, height);
	vec2 atlas = vec2(.255 + (UV.x-.5)*.147*UV2.y, .353-UV.y*.302);
	vec3 pixels = texture(photo,atlas).rgb;
	float rib = 1.-smoothstep(.035,.091,edge);
	float grooves = .5+.5*sin(UV.x*79.+UV.y*4.1);
	float weather = rain ? .78 : 1.;
	float stem = step(1.5,UV2.x);
	float petal = step(.5,UV2.x)-stem;
	float wax = 1.-step(-.5,UV2.x);
	vec3 leaf = COLOR.rgb*(.79+deep*.45+rib*.18);
	leaf *= mix(vec3(.74,.76,.86)+pixels*1.45, vec3(.84,.92,.97)+pixels*.54,wax);
	vec3 velour = COLOR.rgb * (.73+.22*UV.y+.11*edge+.056*grooves+.36*pixels.g);
	ALBEDO = mix(mix(leaf,velour,petal),COLOR.rgb,stem)*weather;
	NORMAL_MAP = texture(relief,atlas).rgb;
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Match both sides of a moving blade. The vein runs along V.
	vec3 vein=texture(ribs,vec2(UV.x,1.-UV.y)).rgb;
	vec3 fleck=texture(petal_map,UV).rgb-vec3(.5,.091,.5);
	NORMAL_MAP.xy+=vec2(1.,-1.)*(vein.xy-.5)*(.64-.41*petal)*(1.-stem);
	ALBEDO*=1.+(1.-stem)*(.225*vein.b+petal*(.23*fleck.r+.17*fleck.b));
	ALBEDO+=petal*art_color(vec3(.363,.211,.051))*max(.0,fleck.g)*(1.-UV.y);
#endif
	NORMAL_MAP_DEPTH = (1.-stem)*(.56-.36*petal-.34*wax);
	AO = .62+.38*deep;
	ROUGHNESS = (rain ? .38 : .65)+.12*petal-.14*wax;
	SPECULAR = .18+.09*float(rain);
	BACKLIGHT = ALBEDO*(.33+.06*petal-.20*wax);
}
