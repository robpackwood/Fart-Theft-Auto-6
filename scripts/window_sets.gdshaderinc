// Layer 2n is the Cycles back wall. Layer 2n+1 is the freestanding
// furniture, rendered with the same lights and occluders. These are the
// authored display values. art_color() is applied after window shading.
uniform sampler2DArray window_sets : filter_linear_mipmap_anisotropic, repeat_disable;

vec4 window_layer(float layer,vec2 position,float footprint,float flip_x){
	vec2 p=vec2(mix(position.x,1.-position.x,flip_x),1.-position.y);
	float mip=clamp(log2(max(1.,footprint*593.)),0.,7.);
	return textureLod(window_sets,vec3(clamp(p,vec2(.001),vec2(.999)),layer),mip);
}
