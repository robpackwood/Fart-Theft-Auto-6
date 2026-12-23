shader_type spatial;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D velour:repeat_enable,filter_linear_mipmap_anisotropic;
#endif

uniform vec4 fabric : source_color;
varying vec3 surface_at;

void vertex() {
	surface_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float pile = sin(surface_at.x * 170.0) * sin((surface_at.y + surface_at.z) * 131.0);
	float folds = 0.86 + 0.14 * cos(surface_at.x * 27.0);
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	ALBEDO = fabric.rgb * folds * (0.95 + 0.05 * pile + 0.23 * rim);
	ROUGHNESS = 0.88;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec2 uv=vec2(surface_at.x+surface_at.z*.56,surface_at.y+surface_at.z*.49);
	vec3 tuft=texture(velour,uv*1.45).rgb;
	float nap=tuft.r-.52;
	float scuff=tuft.b-.16;
	ALBEDO*=1.+.229*nap+.172*(tuft.g-.65)-.081*scuff;
	ALBEDO+=fabric.rgb*rim*(.08+.19*nap);
	ROUGHNESS=clamp(.832+.112*nap-.16*scuff,.49,.984);
#endif
}
