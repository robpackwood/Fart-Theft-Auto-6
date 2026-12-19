// Trace the reflected direction against a simplified, continuous opposite
// street wall. A glazing band can wrap a corner without restarting the image.
vec3 coastal_glass(vec3 point, vec3 ray, bool at_dusk, bool at_night, bool raining) {
	vec2 looking = ray.xz;
	vec2 street = round((point.xz + sign(looking) * 4.8) / 23.0) * 23.0;
	vec2 opposite = street + sign(looking) * 6.85;
	vec2 travel = (opposite - point.xz) * sign(looking) / max(abs(looking), vec2(0.015));
	float hit = min(68.0, min(travel.x, travel.y));
	vec3 virtual_point = point + ray * hit;
	float across = travel.x < travel.y ? virtual_point.z : virtual_point.x;
	float along = mod(across, 23.0) - 11.5;
	float seed = fract(sin(floor(across / 23.0) * 197.31 + 7.73) * 952.17);
	float roof = 3.1 + floor(seed * 4.0) * 1.67;
	roof += (1.0 - step(2.2, abs(along))) * 1.58;
	float building = (1.0 - smoothstep(4.54, 4.89, abs(along))) * (1.0 - smoothstep(roof - 0.12, roof + 0.15, virtual_point.y));
	float pavement = 1.0 - smoothstep(-1.2, 0.9, virtual_point.y);
	vec2 grid = vec2(along / 2.96 + 0.5, (virtual_point.y - 0.46) / 1.59);
	vec2 panel = abs(fract(grid) - 0.5);
	float windows = 1.0 - smoothstep(0.216, 0.344, max(panel.x, panel.y));
	float light = fract(sin(dot(floor(grid), vec2(113.6, 42.1)) + seed * 13.5) * 733.9);
	float horizon = smoothstep(-0.18, 0.58, ray.y);
	vec3 dawn = at_dusk ? vec3(1.0, 0.56, 0.28) : vec3(0.63, 0.93, 1.0);
	vec3 zenith = at_dusk ? vec3(0.38, 0.29, 0.59) : vec3(0.09, 0.55, 0.79);
	vec3 sky = at_night ? mix(vec3(0.19, 0.18, 0.37), vec3(0.025, 0.04, 0.13), horizon) : mix(dawn, zenith, horizon);
	float streak = sin(14.4 * ray.y + ray.z * 1.7) + 0.47 * sin(ray.x * 11.8 + ray.z * 4.2);
	sky += smoothstep(0.66, 0.91, streak) * (at_night ? 0.035 : 0.093);
	vec3 wall = mix(vec3(0.13, 0.24, 0.32), vec3(0.42, 0.52, 0.54), seed) * (1.0 - windows * 0.60);
	if (at_night) {
		wall = wall * 0.31 + vec3(1.0, 0.48, 0.16) * windows * step(0.66, light) * 0.8;
	} else if (at_dusk) {
		wall *= vec3(1.32, 0.77, 0.75);
	}
	vec3 image = mix(sky, wall, building);
	return mix(image, sky * vec3(0.33, 0.38, 0.45), pavement) * (raining ? 0.71 : 1.0);
}
