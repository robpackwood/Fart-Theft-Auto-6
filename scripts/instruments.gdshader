shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"
global uniform vec4 gas_sun;
varying vec3 panel;

void vertex() {
	panel = VERTEX;
}

void fragment() {
	vec3 coating = COLOR.rgb;
	vec3 linear_paint = art_color(coating);
	// Common chassis coordinates across the fleet. Only the monitor,
	// illuminated controls and the gauge faces are self-lit.
	vec2 p = panel.xy;
	float dash = 1.-step(-.838,panel.z);
	float screen = dash * (1.-step(.15,abs(p.x))) *
		(1.-step(.062,abs(p.y-.831))) * step(-.866,panel.z);
	float gauges = dash * (1.-step(.078,length(vec2(abs(p.x+.429)-.083,p.y-.849))));
	float night = 1.-smoothstep(.08,.91,gas_sun.w);
	float metal = smoothstep(.34,.59,coating.g)*(1.-smoothstep(.08,.23,abs(coating.b-coating.r)));
	float lit = dash*smoothstep(.61,.805,max(coating.r,coating.b));
	float cabin = smoothstep(-.83,-.4,panel.z);
	float shade = mix(.57,.92,smoothstep(.37,1.,panel.y));
	ALBEDO = linear_paint * shade;
	METALLIC = metal*.76;
	ROUGHNESS = mix(.68,.24,metal);
	CLEARCOAT = .81*max(screen,gauges);
	CLEARCOAT_ROUGHNESS = .142;
	vec3 pixels=linear_paint*(screen*1.21 + lit*.68 + gauges*.34);
	EMISSION = pixels*(.62+.41*night)+linear_paint*cabin*vec3(.13,.09,.061);
	AO = shade;
}
