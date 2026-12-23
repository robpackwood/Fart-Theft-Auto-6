shader_type spatial;
#include "res://scripts/power_grid.gdshaderinc"

uniform bool night = false;
uniform vec4 accent:source_color=vec4(0.0);
varying float phase;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	phase = fract(sin(dot(at.xz, vec2(0.131, 0.317))) * 4375.45);
}

void fragment() {
	float beat = fract(TIME * (2016./3600.) + phase);
	float flash = 1.0 - smoothstep(0.10, 0.26, beat);
	ALBEDO = vec3(0.26, 0.055, 0.039);
	ROUGHNESS = 0.29;
	EMISSION = night ? vec3(2.2, 0.15, 0.062) * (0.11 + flash * 0.89) : vec3(0.0);
	if (accent.a>.5) {
		float hot = 1.-smoothstep(.19,.48,abs(UV.y-.5));
		ALBEDO=accent.rgb*.38;
		METALLIC=.28;
		EMISSION=accent.rgb*(night?.94+hot*.64:.23);
	}
	if(gas_city_power.x>.5){
		float current=city_supply(MODEL_MATRIX[3].xyz);
		ALBEDO*=mix(.38,1.,current);
		EMISSION*=mix(.034,1.51,current);
	}
}
