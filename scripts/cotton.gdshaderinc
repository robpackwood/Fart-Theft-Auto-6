#include "res://scripts/object_values.gdshaderinc"
OBJECT_VALUE float shoulder_draw = 0.;
OBJECT_VALUE float chest_offset = 0.;
OBJECT_VALUE vec4 binding_a = vec4(0.);
OBJECT_VALUE vec4 binding_b = vec4(0.);
OBJECT_VALUE vec4 panel_a = vec4(0.);
OBJECT_VALUE vec4 panel_b = vec4(0.);

float sample_ring(vec4 a,vec4 b,int i){
	return i<4?a[i]:b[i-4];
}

vec2 cloth_offset(vec2 ray){
	float sector=mod(atan(ray.x,-ray.y)*1.27323954+8.,8.);
	int i=int(floor(sector));
	int j=(i+1)%8;
	float below=mix(sample_ring(binding_a,binding_b,i),sample_ring(binding_a,binding_b,j),fract(sector));
	float above=mix(sample_ring(panel_a,panel_b,i),sample_ring(panel_a,panel_b,j),fract(sector));
	return vec2(below,above);
}
