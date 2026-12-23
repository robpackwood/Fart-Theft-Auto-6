// Cycles bakes of each handed casting in a four-column sheet. Both wheel
// proxies use the same local Y/Z axes as the close model. Keep the mip
// footprint inside the padded cell even on edge-on or subpixel wheels.
uniform sampler2D wheel_faces : filter_linear_mipmap, repeat_disable;
vec3 street_rim(vec2 p, float series) {
	float r = length(p);
	float pixel = max(.008,length(fwidth(p)));
	float radius = series > 9.5 ? .584 : .714;
	float mask = 1.-smoothstep(radius-.51*pixel,radius+.51*pixel,r);
	vec2 cell = vec2(mod(series,4.),floor(series*.25)) + .5;
	vec2 axis = clamp(-p.yx*(.222/.55)/radius,vec2(-.42),vec2(.42));
	float level = clamp(log2(pixel*52./radius),.0,3.0);
	vec3 ink = textureLod(wheel_faces,(cell+axis)/vec2(4.,3.),level).rgb;
	float rubber = .09 + (1.-smoothstep(.76,1.,r))*.034;
	return mix(vec3(rubber)*vec3(.84,.87,1.),ink,mask);
}
