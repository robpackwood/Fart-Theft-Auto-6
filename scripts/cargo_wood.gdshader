shader_type spatial;
uniform float damage = 0.0;
uniform bool permit_case = false;
uniform bool return_crate = false;
uniform bool laundry_hamper = false;
uniform bool forecast_case = false;
uniform bool silence_case = false;
varying vec3 timber;
varying vec3 face_normal;

void vertex() {
	timber = VERTEX;
	face_normal = NORMAL;
}

void fragment() {
	float grain = sin(timber.y * 145.0 + sin(timber.x * 14.0 + timber.z * 8.0) * 2.0);
	float streak = sin((timber.y + timber.z * 0.13) * 47.0 + timber.x * 3.0);
	float splits = smoothstep(0.86 - damage * 0.32, 0.95, sin((UV.x * 1.6 + UV.y) * 39.0 + sin(UV.x * 23.0)));
	vec3 wood = vec3(0.37, 0.24, 0.12) * (0.88 + grain * 0.075 + streak * 0.13);
	if (return_crate) {
		float band = 1.0 - smoothstep(0.025, 0.038, abs(timber.y + 0.31));
		float chipped = smoothstep(0.17, 0.63, grain * streak * 0.5 + 0.5);
		float side_face = 1.0 - abs(face_normal.y);
		wood = mix(wood, vec3(0.17, 0.39, 0.33), band * chipped * side_face);
	}
	ALBEDO = mix(wood, vec3(0.11, 0.064, 0.03), damage * splits * 0.7);
	ROUGHNESS = 0.87;
	if (permit_case) {
		float abrasion = smoothstep(0.50, 0.95, abs(grain * streak)) * (0.23 + 0.77 * damage);
		ALBEDO = mix(vec3(0.15, 0.24, 0.22), vec3(0.39, 0.42, 0.37), abrasion);
		ROUGHNESS = mix(0.63, 0.88, abrasion);
	}
	if (laundry_hamper) {
		vec2 panel = vec2(abs(face_normal.x) > 0.5 ? timber.z * 18.0 : timber.x * 29.0, timber.y * 9.0);
		vec2 cell = floor(panel);
		vec2 strand = abs(fract(panel) - 0.5) * 2.0;
		float warp = 1.0 - smoothstep(0.65, 0.95, strand.x);
		float weft = 1.0 - smoothstep(0.60, 0.94, strand.y);
		float over = mod(cell.x + cell.y, 2.0);
		float weave = mix(warp * 0.76 + weft * 0.24, warp * 0.24 + weft * 0.76, over);
		float detail = 1.0 - smoothstep(0.18, 0.65, max(fwidth(panel.x), fwidth(panel.y)));
		float band = smoothstep(0.36, 0.42, abs(timber.y));
		vec3 wicker = mix(vec3(0.24, 0.14, 0.073), vec3(0.49, 0.34, 0.17), mix(0.65, weave, detail));
		vec3 lid = vec3(0.21, 0.31, 0.30) * (0.88 + grain * 0.08);
		ALBEDO = mix(wicker, lid, max(band, abs(face_normal.y)));
		ALBEDO *= 1.0 - damage * splits * 0.37;
		ROUGHNESS = mix(0.91, 0.75, band);
	}
	if (forecast_case) {
		float seam = 1.0 - smoothstep(0.013, 0.032, abs(timber.y - 0.28));
		float stripe = 1.0 - smoothstep(0.045, 0.066, abs(timber.y + 0.24));
		float side = 1.0 - abs(face_normal.y);
		vec3 shell = vec3(0.12, 0.25, 0.36) * (0.94 + grain * 0.06 + streak * 0.05);
		ALBEDO = mix(shell, vec3(0.62, 0.43, 0.16), stripe * side);
		ALBEDO *= 1.0 - seam * side * 0.48 - damage * splits * 0.28;
		ROUGHNESS = 0.66;
	}
	if (silence_case) {
		float top = abs(face_normal.y);
		float side = 1.0 - top;
		float along = abs(face_normal.x) > 0.5 ? timber.z : timber.x;
		vec2 quilt = mix(vec2(along, timber.y), timber.xz, top);
		vec2 diagonal = vec2(quilt.x + quilt.y, quilt.x - quilt.y) * 6.0;
		float seam = min(abs(fract(diagonal.x + 0.5) - 0.5), abs(fract(diagonal.y + 0.5) - 0.5));
		float thread = 1.0 - smoothstep(0.012, 0.068, seam);
		float panel = smoothstep(0.025, 0.31, seam);
		float piping = 1.0 - smoothstep(0.021, 0.049, abs(timber.y - 0.29));
		float fabric = sin(quilt.x * 340.0) * sin(quilt.y * 290.0);
		float close_detail = 1.0 - smoothstep(0.007, 0.025, max(fwidth(quilt.x), fwidth(quilt.y)));
		vec3 pad = vec3(0.075, 0.205, 0.146) * (0.75 + panel * 0.37 + fabric * close_detail * 0.07);
		ALBEDO = mix(pad, vec3(0.24, 0.29, 0.16), thread * 0.49);
		ALBEDO = mix(ALBEDO, vec3(0.55, 0.39, 0.20), piping * side * 0.71);
		ALBEDO *= 1.0 - damage * splits * 0.35;
		ROUGHNESS = mix(0.92, 0.66, piping * side);
	}
	if (damage > 0.0) {
		float corner = 1.0 - smoothstep(0.08, 0.33, length(timber.xy - vec2(0.40, 0.24)));
		float scrape = 1.0 - smoothstep(0.018, 0.054, abs(timber.y - 0.24 - (timber.x - 0.40) * 0.61 + grain * 0.018));
		float abrasion = corner * scrape * damage * abs(face_normal.z);
		vec3 exposed = permit_case ? vec3(0.47, 0.48, 0.42) : vec3(0.57, 0.39, 0.21);
		ALBEDO = mix(ALBEDO, exposed, abrasion * 0.86);
		ROUGHNESS = mix(ROUGHNESS, 0.96, abrasion);
	}
}
