// Normalised sidewall coordinates are identical on the steering wheel
// proxy and the distant shell. Filter out spokes smaller than a pixel.
vec3 street_rim(vec2 p) {
	float r = length(p);
	float aa = clamp(0.62*length(fwidth(p)),0.008,0.19);
	float alloy = 1.0 - smoothstep(0.59-aa,0.61+aa,r);
	float lip = smoothstep(0.49-aa,0.51+aa,r);
	float hub = 1.0 - smoothstep(0.11-aa,0.15+aa,r);
	vec2 v = p / max(0.001,r);
	vec2 pair = vec2(v.x*v.x-v.y*v.y,2.0*v.x*v.y);
	float blade = v.x*(pair.x*pair.x-pair.y*pair.y)-2.0*v.y*pair.x*pair.y;
	float spoke = smoothstep(0.19,0.86,blade);
	spoke = mix(spoke,0.34,smoothstep(0.048,0.16,aa));
	float edge = max(hub,lip);
	float metal = 0.19 + 0.33*spoke + edge*(0.38-0.25*spoke);
	float tyre = 0.094 + (1.0-smoothstep(0.68,1.0,r))*0.045;
	return mix(vec3(tyre)*vec3(0.84,0.87,1.0),vec3(metal)*vec3(0.92,0.96,1.0),alloy);
}
