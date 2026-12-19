shader_type spatial;

uniform vec4 dye : source_color;
uniform bool wet = false;
uniform vec2 awning_wind = vec2(0.0);
varying vec2 cloth;
varying vec3 location;
varying float loose_edge;
varying float panel;

void vertex() {
	location = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	cloth = location.xy;
	loose_edge = clamp(0.5 - VERTEX.y, 0.0, 1.0);
	panel = VERTEX.x;
	float gust = clamp(length(awning_wind), 0.0, 1.0);
	float wave = sin(location.x * 4.1 + location.z * 1.6 - TIME * (3.2 + gust * 2.0));
	float swing = clamp(awning_wind.y * 0.12 + wave * gust * (wet ? 0.30 : 0.46), -0.44, 0.44);
	VERTEX.z += swing * loose_edge * loose_edge;
	VERTEX.y += abs(swing) * loose_edge * 0.18;
}

void fragment() {
	float pixel_span = max(length(dFdx(cloth)), length(dFdy(cloth)));
	float detail = 1.0 - smoothstep(0.005, 0.024, pixel_span);
	float weave = sin(cloth.x * 213.0) * sin(cloth.y * 191.0) * 0.052 * detail;
	// The stitched piping follows each scallop, including during a gust.
	float edge = loose_edge + (1.0 - cos(panel * 6.283185)) * 0.113;
	if (edge > 1.0) discard;
	float hem = smoothstep(0.80, 0.89, edge);
	float piping = 1.0 - smoothstep(0.012, 0.036, abs(edge - 0.922));
	float stitch = (1.0 - smoothstep(0.016, 0.045, abs(edge - 0.89))) *
		smoothstep(0.10, 0.32, abs(fract(cloth.x * 120.0) - 0.5)) * detail;
	float damp = wet ? 0.14 + 0.12 * sin(location.x * 16.5 + location.y * 6.4) : 0.0;
	ALBEDO = dye.rgb * (0.92 + weave - hem * 0.11 + stitch * 0.16 - damp) + piping*0.21;
	ROUGHNESS = wet ? 0.73 : 0.94;
}
