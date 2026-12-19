shader_type spatial;

varying vec3 casting_position;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	casting_position = VERTEX;
}

void fragment() {
	vec3 p = casting_position;
	float mottling = noise3(p * 5.0) * 0.72 + noise3(p * 21.0) * 0.28;
	float runoff = noise3(p * vec3(15.0, 1.0, 15.0));
	float patina = smoothstep(0.37, 0.67, mottling * 0.74 + runoff * 0.26);
	float cast_grain = noise3(p * 83.0) - 0.5;
	ALBEDO = mix(vec3(0.37, 0.24, 0.10), vec3(0.13, 0.32, 0.26), patina) * (1.0 + cast_grain * 0.17);
	METALLIC = mix(0.76, 0.29, patina);
	ROUGHNESS = mix(0.32, 0.80, patina) + cast_grain * 0.08;
}
