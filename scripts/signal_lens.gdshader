shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"

uniform vec4 tint : source_color;
OBJECT_VALUE float lens_damage = 0.0;
uniform bool lit = false;
uniform bool braking = false;
uniform bool fluted_tail = false;
uniform bool split_tail = false;
uniform bool imported_tail = false;
uniform sampler2D lens_texture : source_color, filter_linear_mipmap_anisotropic;
varying vec2 lens_at;
varying vec3 model_at;

void vertex() {
	lens_at = split_tail ? VERTEX.xy / vec2(.2145,.0945) : VERTEX.xy * 2.0;
	model_at = VERTEX;
}

void fragment() {
	float radius = length(lens_at * vec2(1.0, 0.78));
	float gasket = smoothstep(0.70, 0.96, radius);
	vec2 cell = fract(lens_at * 6.5) - 0.5;
	float diode = 1.0 - smoothstep(0.14, 0.34, length(cell));
	ALBEDO = mix(tint.rgb * (0.19 + 0.11 * diode), vec3(0.027), gasket);
	float output_strength = braking ? 3.4 : (lit ? 1.0 : 0.0);
	EMISSION = tint.rgb * output_strength * (0.32 + 0.78 * diode) * (1.0 - gasket);
	ROUGHNESS = mix(0.25, 0.79, gasket);
	if (fluted_tail) {
		float flutes = 0.5 + 0.5 * cos(lens_at.x * PI * 13.0);
		float ridge = smoothstep(0.62, 0.98, flutes);
		float width = fwidth(lens_at.x);
		ridge *= 1.0 - smoothstep(0.025, 0.11, width);
		float reflector = 1.0 - smoothstep(0.09, 0.15, abs(lens_at.y + 0.36));
		float face = 1.0 - gasket;
		ALBEDO += tint.rgb * (ridge * 0.09 + reflector * 0.20) * face;
		EMISSION += tint.rgb * output_strength * (ridge * 0.16 + reflector * 0.11) * face;
		ROUGHNESS -= ridge * face * 0.07;
	}
	if (split_tail) {
		float inset = max(abs(lens_at.x) * 0.82 + abs(lens_at.y) * 0.09, abs(lens_at.y));
		float seal = smoothstep(0.79, 0.93, inset);
		float divider = 1.0 - smoothstep(0.024, 0.063, abs(lens_at.y + 0.16));
		float upper = smoothstep(-0.14, -0.08, lens_at.y);
		float prism = 0.5 + 0.5 * cos(lens_at.x * 49.0);
		float facets = mix(0.50, prism, 1.0 - smoothstep(0.025, 0.085, fwidth(lens_at.x)));
		float red_panel = (1.0 - seal) * (1.0 - divider);
		float lower_reflector = (1.0 - upper) * (0.65 + diode * 0.35);
		ALBEDO = mix(vec3(0.027), tint.rgb * (0.24 + facets * 0.14 + lower_reflector * 0.11), red_panel);
		EMISSION = tint.rgb * red_panel * (0.64 + facets * 0.36)
			* (braking ? mix(0.7, 3.45, upper) : (lit ? mix(0.65, 0.37, upper) : 0.0));
		ROUGHNESS = mix(0.22 + facets * 0.09, 0.74, seal);
	}
	if (imported_tail) {
		vec3 lens = texture(lens_texture, UV).rgb;
		float phase = model_at.z * 244.0;
		float detail = 1.0 - smoothstep(0.42, 1.65, fwidth(phase));
		float prism = mix(0.5, 0.5 + 0.5 * cos(phase), detail);
		float reflector = smoothstep(0.01, 0.29, lens.r - lens.g * 0.55);
		ALBEDO = lens * (0.87 + prism * 0.23);
		ROUGHNESS = mix(0.56, 0.23 + prism * 0.10, reflector);
		float power = braking ? 1.85 : (lit ? 0.47 : 0.0);
		EMISSION = tint.rgb * reflector * power * (0.69 + prism * 0.31);
	}
	if (lens_damage > 0.0) {
		vec2 point = lens_at*vec2(1.9,1.0);
		float radius_d = length(point);
		float bearing = atan(point.y,point.x+0.00001);
		float slash = abs(fract(bearing*(11.0/TAU)+0.5+0.06*sin(radius_d*18.0))-0.5);
		float line = 1.0-smoothstep(0.016,0.12,slash*radius_d);
		float glass = lens_damage*line;
		ALBEDO = mix(ALBEDO,vec3(0.045,0.052,0.064),lens_damage)+vec3(0.42,0.47,0.54)*glass;
		EMISSION *= 1.0-lens_damage;
		ROUGHNESS += 0.33*lens_damage;
	}
}
