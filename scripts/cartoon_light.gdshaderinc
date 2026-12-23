// Rough diffuse wrap and a continuous microfacet highlight keep skin, cloth,
// plaster and metal responsive to changing light angles and wetness.
void light() {
	vec3 n = normalize(NORMAL);
	vec3 h = normalize(LIGHT + VIEW);
	float nl = clamp(dot(n,LIGHT),0.0,1.0);
	float nv = max(dot(n,VIEW),0.025);
	float nh = max(dot(n,h),0.0);
	float vh = max(dot(VIEW,h),0.0);
	float rough = clamp(ROUGHNESS,0.24,1.0);
	float back = 0.5 + 2.0 * vh*vh * rough;
	float diffuse = mix(1.0,back,pow(1.0-nl,5.0)) * mix(1.0,back,pow(1.0-nv,5.0));
	vec3 incident = LIGHT_COLOR * ATTENUATION * nl / PI;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	DIFFUSE_LIGHT += ALBEDO * incident * diffuse;
#else
	DIFFUSE_LIGHT += incident * diffuse;
#endif
	float a2 = rough*rough*rough*rough;
	float d = nh*nh*(a2-1.0)+1.0;
	float ggx = a2 / max(d*d,0.00001);
	float k = (rough+1.0)*(rough+1.0)*0.125;
	float visibility = 0.25 / (mix(nv,1.0,k) * mix(nl,1.0,k));
	float fresnel = mix(0.034,1.0,pow(1.0-vh,5.0));
	SPECULAR_LIGHT += incident * ggx * visibility * fresnel;
}
