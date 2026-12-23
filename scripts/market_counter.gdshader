shader_type spatial;

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D polished_slab : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world_at;
varying vec3 box_at;
varying vec3 face;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	box_at = VERTEX;
	face = NORMAL;
}

vec2 chip_seed(vec2 cell) {
	vec3 seed = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	seed += dot(seed, seed.yzx + 19.19);
	return fract((seed.xx + seed.yz) * seed.zy);
}

void fragment() {
	vec2 side = vec2(abs(face.x) > 0.5 ? world_at.z : world_at.x, world_at.y);
	vec2 p = mix(side, world_at.xz, abs(face.y));
	float grains = texture(stone, p * 5.8).r;
	float mottling = texture(stone, p * 1.38 + 0.35).r;
	float rim = smoothstep(0.37, 0.5, max(abs(box_at.x), abs(box_at.z)));
	vec3 terrazzo = mix(vec3(0.26, 0.24, 0.20), vec3(0.52, 0.47, 0.39), mottling);
	vec2 grid = p * 29.0;
	vec2 seed = chip_seed(floor(grid));
	vec2 chip_at = abs(fract(grid) - (0.25 + seed * 0.5));
	float shape = max(chip_at.x + chip_at.y * 0.40, chip_at.y + chip_at.x * 0.32);
	float footprint = max(length(dFdx(grid)), length(dFdy(grid)));
	float chips = (1.0 - smoothstep(0.08, 0.17 + footprint * 0.19, shape))
		* (1.0 - smoothstep(0.30, 0.85, footprint));
	vec3 aggregate = mix(vec3(0.19, 0.16, 0.13), vec3(0.66, 0.59, 0.48), step(0.38, seed.x));
	ALBEDO = mix(terrazzo * (0.77 + 0.38 * grains), aggregate, chips * 0.72) + vec3(0.045) * rim;
	ROUGHNESS = 0.67 + grains * 0.15 - rim * 0.12;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 faults=texture(polished_slab,p*.834).rgb;
	ALBEDO*=1.+.17*(faults.b-.5)-.173*faults.r-.102*faults.g;
	ROUGHNESS=clamp(ROUGHNESS-.14+.068*faults.r+.122*(faults.b-.5),.27,.865);
#endif
}
