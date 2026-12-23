// Project the view onto the same world-aligned UVs as the photograph.
// Stop increasing the offset near a silhouette, where a flat mesh cannot
// show the true outline of a projecting brick.
vec2 floor_slope(vec3 eye) {
	return eye.xz / max(0.0001,max(abs(eye.y),length(eye)*0.32));
}

float relief_weight(vec2 dx, vec2 dy) {
	// Beyond a 24-texel footprint the graded base material takes over.
	return 1.0 - smoothstep(0.0019,0.01172,max(length(dx),length(dy)));
}

// Neutral values are means of each linear source map. A flat or distant
// sample therefore leaves the existing broad-scale lighting unchanged.
vec3 relief_response(vec3 measured, vec3 neutral, vec3 gain, float fade) {
	return clamp((measured-neutral)*gain,vec3(-0.42,-0.22,-0.34),vec3(0.075,0.18,0.31))*fade;
}

vec2 scan_surface(sampler2D depths, sampler2D finish, vec2 uv, vec2 slope,
		vec3 neutral, vec3 gain, float depth_scale, out vec3 change) {
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float fade = relief_weight(dx,dy);
	change = vec3(0.0);
	if (fade < 0.001 || depth_scale == 0.0) {
		return uv;
	}
	// A predictor and one correction. Keep the original pixel footprint
	// across the two taps so the relief never inflates its own mip level.
	float first = textureGrad(depths,uv,dx,dy).r;
	vec2 offset = slope * (depth_scale*fade);
	vec2 q = uv + offset*clamp((first-neutral.b)*gain.b,-0.34,0.31);
	float second = textureGrad(depths,q,dx,dy).r;
	vec3 measured = vec3(textureGrad(finish,q,dx,dy).rg,mix(first,second,0.55));
	change = relief_response(measured,neutral,gain,fade);
	return uv + slope*depth_scale*change.b;
}
