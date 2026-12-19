uniform vec4 rear_light_frame = vec4(0.0, 0.0, 0.0, 1.0);
uniform float rear_light_strength = 0.0;
uniform float reverse_light_strength = 0.0;
uniform vec2 headlight_origin = vec2(0.0);
uniform float headlight_strength = 0.0;

vec3 rear_road_light(vec2 position, float film_amount, float breakup) {
	if (film_amount <= 0.0 || rear_light_strength + reverse_light_strength <= 0.0) {
		return vec3(0.0);
	}
	vec2 delta = position - rear_light_frame.xy;
	vec2 rear = rear_light_frame.zw;
	float along_rear = dot(delta, rear);
	float across_rear = abs(dot(delta, vec2(rear.y, -rear.x)));
	float reach = smoothstep(-0.08, 0.31, along_rear) * (1.0 - smoothstep(0.55, 3.4, along_rear));
	float lateral = abs(across_rear - 0.66);
	float reflection = reach * (1.0 - smoothstep(0.06, 0.21 + max(0.0, along_rear) * 0.12, lateral));
	float reverse_lateral = abs(across_rear - 0.42);
	float reverse_reflection = reach * (1.0 - smoothstep(0.58, 2.64, along_rear))
		* (1.0 - smoothstep(0.04, 0.14 + max(0.0, along_rear) * 0.09, reverse_lateral));
	vec3 red = vec3(0.83, 0.067, 0.044) * reflection * rear_light_strength;
	vec3 white = vec3(0.67, 0.79, 0.93) * reverse_reflection * reverse_light_strength;
	return (red + white) * film_amount * breakup;
}

vec3 front_road_light(vec2 position, float film_amount, float breakup) {
	if (film_amount <= 0.0 || headlight_strength <= 0.0) {
		return vec3(0.0);
	}
	vec2 forward = -rear_light_frame.zw;
	vec2 delta = position - headlight_origin;
	float along = dot(delta, forward);
	float across = abs(dot(delta, vec2(forward.y, -forward.x)));
	float reach = smoothstep(0.12, 1.2, along) * (1.0 - smoothstep(2.6, 10.0, along));
	float spread = 0.12 + max(0.0, along) * 0.12;
	float beam = 1.0 - smoothstep(spread * 0.30, spread, abs(across - 0.69));
	return vec3(0.92, 0.74, 0.45) * film_amount * reach * beam * breakup * headlight_strength;
}
