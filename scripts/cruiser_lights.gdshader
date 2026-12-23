shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"

uniform float pulse;
global uniform vec4 gas_sun;

void vertex() {
	COLOR.rgb = art_color(COLOR.rgb);
}

void fragment() {
	vec3 tint = COLOR.rgb;
	ALBEDO = tint;
	ROUGHNESS = .49;
	if (UV.x > 1.5) {
		// Faceted optics and individual emitters on a polished backing.
		// Fade fine ridges before they can alias during rapid motion.
		vec2 cell = UV2 * vec2(UV.x>2.5 ? 5. : 3., 2.);
		vec2 p = fract(cell) - .5;
		float aa = clamp(length(fwidth(cell))*.41,.016,.66);
		float detail = 1.-smoothstep(.18,.56,aa);
		float d = length(p);
		float socket = mix(.5,1.-smoothstep(.42-aa,.44+aa,d),detail);
		float core = mix(.24,1.-smoothstep(.145-aa,.174+aa,d),detail);
		float ring = mix(.18,1.-smoothstep(.028,.067+aa,abs(d-.33)),detail);
		float pin = smoothstep(.21,.56,max(abs(UV2.x-.5),abs(UV2.y-.5)));
		float fired = max(0.,pulse*UV.y);
		float micro = cos(118.*UV2.y)*detail;
		float normal_gain = clamp(abs(dot(NORMAL,VIEW)),0.,1.);
		ALBEDO = tint*(.56+.22*ring+.08*micro+.28*socket)+vec3(.063*core+.051*ring);
		vec3 power = tint*(1.2+socket+ring*.38)+vec3(core*.68);
		EMISSION = power*fired*(.84+.38*normal_gain)*(1.-.29*pin)+tint*.061;
		METALLIC = .19;
		ROUGHNESS = .195+.044*micro;
		SPECULAR = .65;
	} else if (UV.x>.5) {
		METALLIC = .65;
		ROUGHNESS = .31;
		ALBEDO *= .96+.039*cos(56.*UV2.x);
	}
}
