shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://scripts/tree_wind.gdshaderinc"

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D leaf_cells : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D cutout : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool fern = false;
varying float reach;
varying flat float phase;

void vertex() {
	phase = bend_tree(VERTEX, UV2, MODEL_MATRIX, TIME);
	reach = UV2.x;
	// Blend the folded normal with an outward canopy normal. Grazing light
	// should still reach both sides of the leaves at the edge of the crown.
	if (UV.x < 1.5) {
		vec3 outward = normalize(vec3(VERTEX.x, .47, VERTEX.z));
		NORMAL = normalize(NORMAL + .47 * outward + vec3(0., .26, 0.));
	}
}

void fragment() {
	float branch = step(1.5, UV.x);
	float footprint = max(length(dFdx(UV)), length(dFdy(UV)));
	float distant = smoothstep(.003, .047, footprint);
	float threshold = mix(.45, fern ? .16 : .265, distant);
	float coverage = texture(cutout, UV).r;
	ALPHA = mix(coverage, 1., branch);
	ALPHA_SCISSOR_THRESHOLD = threshold;

	vec3 leaf = texture(photo, UV).rgb;
	float seed = .5 + .5 * cos(phase * 3.6);
	vec3 tint = mix(vec3(.67, 1.18, 1.33), vec3(1.13, 1.25, .82), .71 * reach + .29 * seed);
	float sun = .91 + .65 * reach;
	float border = 1. + .65 * distant * (1. - coverage);
	vec3 paint = leaf * tint * sun * COLOR.rgb * border * (wet ? .79 : 1.);
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Vary the nutrients and blemishes between individual leaf sprays.
	// Keep the existing silhouette and branch colour on the distant LOD.
	if(distant<.99 && branch<.5){
		vec3 cells=textureLod(leaf_cells,UV*3.73+vec2(seed,phase),
			log2(max(1.,footprint*1909.76))).rgb-vec3(.493,.037,.615);
		paint*=1.+(1.-distant)*(vec3(.27,.18,-.06)*cells.r
			-vec3(.19,.42,.53)*cells.g+.083*cells.b);
	}
#endif
	ALBEDO = mix(paint, vec3(.087, .046, .018), branch);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = (1. - branch) * (.54 - .35 * distant);
	AO = .68 + .32 * reach;
	BACKLIGHT = ALBEDO * (1. - branch) * .66;
	ROUGHNESS = mix(wet ? .42 : .71, .91, branch);
	SPECULAR = wet ? .25 : .12;
}
