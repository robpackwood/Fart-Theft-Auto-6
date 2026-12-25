// Nine metres of Blender Ocean with the long swell removed. Keep
// displacement, buoyancy, collision and the swim clock on one solution.
uniform sampler2DArray wind_sea : repeat_enable, filter_linear_mipmap;

vec4 surface_frame(vec2 uv,float frame){
	float k=floor(frame);
	vec4 a=texture(wind_sea,vec3(uv,mod(k,128.)));
	vec4 b=texture(wind_sea,vec3(uv,mod(k+1.,128.)));
	return (mix(a,b,fract(frame))-.5)*vec4(.96,.96,.27,1.58);
}

vec4 wind_ripples(vec2 p,float seconds,float metres,float storm){
	mat2 turn=mat2(vec2(.924,.382),vec2(-.382,.924));
	vec4 main=surface_frame(p/9.,seconds*16.);
	// Shorter waves travel more slowly, at sqrt(wavelength) relative
	// speed. Their different bearing also breaks up the square repeat.
	if(metres<67.){
		float amount=1.-smoothstep(27.,67.,metres);
		vec4 small=surface_frame(turn*p*.25+vec2(.154,.665),seconds*24.+21.);
		main.xy+=small.xy*turn*(.41*amount);
		main.zw+=small.zw*vec2(.182,.38)*amount;
	}
	main.xy*=.63+.69*storm;
	return main;
}
