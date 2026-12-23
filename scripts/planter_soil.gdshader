shader_type spatial;

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D chip_field : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D aggregate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil_bump : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool wet = false;
varying vec2 ground_position;

float grain(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	ground_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = ground_position;
	float grit = texture(aggregate, p * 1.8).r;
	vec2 chip_grid = p * 13.0;
	vec2 cell = floor(chip_grid);
	float seed = grain(cell);
	vec2 offset = fract(chip_grid) - vec2(0.28 + seed * 0.44, 0.48);
	float angle = grain(cell + 19.0) * 6.2831853;
	vec2 direction = vec2(cos(angle), sin(angle));
	vec2 chip = vec2(dot(offset, direction), dot(offset, vec2(-direction.y, direction.x)));
	float detail = 1.0 - smoothstep(0.17, 0.7, max(fwidth(chip_grid.x), fwidth(chip_grid.y)));
	float bark = (1.0 - smoothstep(0.72, 1.0, length(chip / vec2(0.45, 0.16)))) * step(0.37, seed) * detail;
	float pocket = sin(p.x * 2.9 + cos(p.y * 2.2)) * sin(p.y * 1.8);
	vec3 soil = vec3(0.21, 0.139, 0.086) * (0.72 + grit * 0.64 + pocket * 0.13);
	vec3 mulch = mix(vec3(0.17, 0.103, 0.063), vec3(0.30, 0.21, 0.128), seed);
	float damp = wet ? smoothstep(-0.65, 0.71, pocket) : 0.0;
	ALBEDO = mix(soil, mulch, bark * 0.82) * (1.0 - damp * 0.34);
	ALBEDO=mix(ALBEDO,texture(aggregate,p*0.91).rgb,0.82)*(1.0-damp*0.38);
	NORMAL_MAP=texture(soil_bump,p*0.91).rgb;
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 chips=texture(chip_field,p*1.32).rgb-vec3(.5,.5,.617);
	NORMAL_MAP.xy+=chips.xy*.495;
	ALBEDO*=1.+chips.z*vec3(.64,.471,.376);
	AO=clamp(.88+.245*chips.z,.58,1.);
#endif
	NORMAL_MAP_DEPTH=0.84;
	ROUGHNESS = mix(0.94, 0.59, damp);
}
