shader_type spatial;
uniform vec4 color : source_color;
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap;
uniform bool wet = false;
varying vec3 world_pos;
varying vec3 world_normal;
varying vec2 roof_uv;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	roof_uv = VERTEX.xz + vec2(0.5);
}

void fragment() {
	vec2 p = world_pos.xz;
	float stone = texture(grit, p * 0.63).r;
	vec2 seam_uv = fract(p / vec2(1.23, 3.7));
	float seam = (1.0 - smoothstep(0.007, 0.028, min(seam_uv.x, seam_uv.y))) * abs(world_normal.y);
	float deposits = sin(p.x * 2.34 + cos(p.y * 1.17)) * 0.055;
	float top = smoothstep(0.65, 0.95, world_normal.y);
	float edge = min(min(roof_uv.x, 1.0 - roof_uv.x), min(roof_uv.y, 1.0 - roof_uv.y));
	float tar = top * (1.0 - smoothstep(0.013, 0.053, edge)) * (0.65 + stone * 0.35);
	float pools = smoothstep(0.29, 0.83, sin(p.x * 1.03 + sin(p.y * 1.49)) * cos(p.y * 1.16)) * top;
	float water = wet ? pools : 0.0;
	vec3 roofing = color.rgb * (0.69 + stone * 0.57 + deposits - seam * 0.24);
	roofing = mix(roofing, vec3(0.052, 0.049, 0.047), tar * 0.68);
	ALBEDO = roofing * (1.0 - water * 0.30) + vec3(0.022, 0.032, 0.041) * water;
	ROUGHNESS = mix(0.93 - tar * 0.12, 0.24, water);
}
