#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
// Shared 1.16 m casting of the two sizes of stone embedded in bitumen.
// RG = tangent normal, B = local mineral contrast, A = void fraction.
uniform sampler2D compression_bed : repeat_enable, filter_linear_mipmap_anisotropic;
vec4 aggregate_grit(vec2 point,vec2 dx,vec2 dy) {
	float span=max(length(dx),length(dy));
	float fade=1.-smoothstep(.004,.028,span);
	if(fade<=0.)return vec4(0.);
	// Orient the bed obliquely and disturb its phase at a much longer
	// wavelength. A stone continues through the road and all its stripes.
	vec2 grain=point+.244*vec2(sin(point.y*.911+point.x*.149),sin(point.x*.723));
	mat2 spin=mat2(vec2(.8,.6),vec2(-.6,.8));
	vec2 uv=spin*grain/1.16;
	vec4 cast=textureGrad(compression_bed,uv,spin*dx/1.16,spin*dy/1.16);
	vec2 slope=vec2(cast.x-.5,.5-cast.y)*spin;
	float open_pit=smoothstep(.155,.79,cast.w);
	return vec4(slope.x,-slope.y,cast.z-.5,open_pit)*fade;
}
#endif
