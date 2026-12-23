// R/G/B retain the old bitumen bake in layer zero. Four contact strips
// span that layer's alpha channel. One longitudinal repeat is 1.056 m.
uniform sampler2DArray bitumen_field : repeat_enable, filter_linear_mipmap_anisotropic;

float contact_print(float cross_m, float length_m, float pattern, float pixel) {
	float u = clamp(cross_m/.264+.5,.018,.982);
	float lod = log2(max(1.,pixel*1454.54));
	vec3 st = vec3((u+pattern)*.25,length_m/1.056,0.);
	return textureLod(bitumen_field,st,lod).a;
}
