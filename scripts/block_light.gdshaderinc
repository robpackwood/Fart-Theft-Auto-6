// A distant field for polished surfaces. Keep the high frequencies for
// glass and broaden the footprint over dirty paint. Explicit gradients
// keep LOD continuous across cube seams and the edge of each object.
uniform samplerCube puff_day : source_color, filter_linear_mipmap;
uniform samplerCube puff_night : source_color, filter_linear_mipmap;

vec3 reflected_block(vec3 d,float area,float spread,float sun){
	float level=clamp(log2(1.+max(.59*area,spread)*249.)-.46,.0,7.);
	vec3 day=textureLod(puff_day,d,level).rgb;
	vec3 dark=textureLod(puff_night,d,level).rgb;
	float bright=smoothstep(.0,.49,sun);
	vec3 scene=mix(dark,day,bright);
	// The camera exposures are display-referred. Reinstate a little
	// of the energy of the white lights lost to the tone curve.
	return scene*(1.+(.71-.41*bright)*smoothstep(.44,.93,max(max(scene.r,scene.g),scene.b)));
}
