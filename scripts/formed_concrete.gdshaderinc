#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D spalling:repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D broom_finish:repeat_enable,filter_linear_mipmap_anisotropic;
vec3 broom_marks(vec2 p,vec2 dx,vec2 dy){
	float fade=1.-smoothstep(.021,.092,max(length(dx),length(dy)));
	if(fade<.001)return vec3(.0);
	vec3 chip=textureGrad(broom_finish,p*.939,dx*.939,dy*.939).rgb;
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 aggregate=textureGrad(spalling,p*1.724,dx*1.724,dy*1.724).rgb-vec3(.064,.005,.505);
	chip+=vec3(.51*aggregate.r,.77*aggregate.g,.37*aggregate.b+.17*aggregate.r);
#endif
	return (chip-vec3(.5,.039,.501))*fade;
}

float concrete_tone(vec3 mark,float soak){
	return 1.+.142*mark.r-.42*mark.g+.398*mark.b-soak*max(.0,mark.g-.06)*.21;
}
