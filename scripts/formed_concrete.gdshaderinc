uniform sampler2D broom_finish:repeat_enable,filter_linear_mipmap_anisotropic;
vec3 broom_marks(vec2 p,vec2 dx,vec2 dy){
	float fade=1.-smoothstep(.021,.092,max(length(dx),length(dy)));
	if(fade<.001)return vec3(.0);
	vec3 chip=textureGrad(broom_finish,p*.939,dx*.939,dy*.939).rgb;
	return (chip-vec3(.5,.039,.501))*fade;
}

float concrete_tone(vec3 mark,float soak){
	return 1.+.142*mark.r-.42*mark.g+.398*mark.b-soak*max(.0,mark.g-.06)*.21;
}
