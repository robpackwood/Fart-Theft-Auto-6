shader_type spatial;
render_mode cull_disabled, unshaded;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D caustics : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D seashells : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D shoal : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bottom : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D silt : repeat_enable, filter_linear_mipmap_anisotropic;
global uniform float gas_tide_time;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float alt=sin(dot(world.xz,vec2(.38,.143)))+.76*sin(dot(world.xz,vec2(-.43,.703)));
	alt+=.44*sin(dot(world.xz,vec2(.96,.612)));
	world.y+=alt*.482;
	VERTEX.y+=alt*.482;
}
void fragment(){
	float t=gas_tide_time;
	vec2 uv=world.xz;
	vec3 current=texture(silt,uv*.041+vec2(.034,.012)*t).rgb;
	vec3 sand=texture(bottom,uv*.346+current.rg*.014).rgb;
	vec3 ripples=texture(shoal,uv*.147+current.xy*.041).rgb;
	vec3 glint=texture(shoal,uv.yx*.136+vec2(.15,.08)*t*.113+current.yx*.068).rgb;
	float kelp=smoothstep(.458,.658,texture(silt,uv*.033).g);
	vec3 ground=mix(sand*vec3(.162,.621,.556),vec3(.016,.095,.083),kelp);
	float band=glint.x*ripples.x*2.13+.19*glint.x;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 pool=texture(caustics,uv*.175+current.xy*.268+vec2(.024,-.018)*t).rgb;
	vec3 shell=texture(seashells,uv*.46+.012*ripples.xy).rgb;
	ground*=.98+.31*(shell.x-.5)+.24*(shell.y-.5)+.52*(shell.z-.286);
	band+=pool.r*(.28+.73*glint.x)+.068*(pool.g-.5);
	ground+=vec3(.0,.007,.02)*pool.b;
#endif
	float rim=max(.0,1.-abs(world.y+6.35)*.24);
	ALBEDO=(.613+.55*ripples.y+band)*ground+vec3(.014,.254,.215)*rim*(.13+band);
}
