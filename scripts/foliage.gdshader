shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D cutout : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool wet = false;
uniform bool fern = false;
uniform vec2 crown_wind = vec2(0.0);
varying float reach;
varying float sky_access;
varying float phase;

void vertex() {
	phase = dot(MODEL_MATRIX[3].xz,vec2(0.713,0.423));
	reach = smoothstep(0.08,0.61,length(VERTEX));
	sky_access = smoothstep(-0.53,0.57,VERTEX.y);
	vec3 draft = vec3(crown_wind.x,0.0,crown_wind.y);
	vec2 local_draft = vec2(dot(draft,normalize(MODEL_MATRIX[0].xyz)),dot(draft,normalize(MODEL_MATRIX[2].xyz)));
	float sway = sin(TIME*1.72+phase)+0.31*sin(TIME*3.17+phase+VERTEX.z*2.2);
	VERTEX.xz += (local_draft*(0.045+sway*0.025)+vec2(0.019*sway,0.011*cos(TIME+phase)))*reach;
	float flutter = sin(4.6*TIME+phase+VERTEX.x*8.36+VERTEX.y*7.4);
	VERTEX.y += flutter * UV2.x * reach * (0.011+0.012*length(crown_wind));
}

void fragment() {
	// Lower coverage threshold as the cutout mipmaps start to merge.
	// This preserves the density of the tiny jacaranda leaflets at speed.
	float footprint = max(length(dFdx(UV)),length(dFdy(UV)));
	float distant = smoothstep(0.003,0.047,footprint);
	float threshold = mix(0.47,fern ? 0.157 : 0.27,distant);
	vec3 leaf = texture(photo,UV).rgb;
	float coverage = texture(cutout,UV).r;
	vec3 veins = texture(relief,UV).rgb;
	float branch = 1.0-step(0.01,COLOR.a);
	ALPHA = mix(coverage,1.0,branch);
	ALPHA_SCISSOR_THRESHOLD = threshold;
	float seed = 0.5+0.5*cos(phase*3.6);
	vec3 tint = mix(vec3(0.65,1.07,1.22),vec3(1.07,1.21,0.82),0.71*sky_access+0.29*seed);
	float sun = 0.68+0.44*sky_access+0.24*reach;
	// Diffuse atlases with black margins already include partial coverage.
	// Unpremultiply gently at a distance to avoid a black fringe.
	float border = fern ? 1.0+0.57*distant*(1.0-coverage) : 1.0;
	vec3 paint = leaf*tint*sun*COLOR.rgb*border*(wet ? 0.78 : 1.0);
	ALBEDO = mix(paint,art_color(COLOR.rgb)*sun,branch);
	NORMAL_MAP = veins;
	NORMAL_MAP_DEPTH = (1.0-branch)*(0.58-0.33*distant);
	AO = 0.52+0.37*reach+0.11*sky_access;
	BACKLIGHT = ALBEDO * (1.0-branch) * 0.47;
	ROUGHNESS = mix(wet ? 0.37 : 0.69,0.91,branch);
	SPECULAR = wet ? 0.30 : 0.14;
}
