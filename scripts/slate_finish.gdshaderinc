// The course runs downslope. Cross joints are staggered in Blender.
// Keep height in metres so the relief survives different pitches.
uniform sampler2D split_slate:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D slate_courses:repeat_enable,filter_linear_mipmap_anisotropic;
vec3 slate_finish(vec3 dye,vec2 plane,vec2 address,float age,float rain,
		inout float height,inout float roughness){
	vec4 tile=texture(slate_courses,plane/vec2(2.2,1.576)+floor(address)/8.);
	vec3 stone=texture(split_slate,plane*.717+address).rgb;
	float weather=stone.g*(.064+.419*age);
	float gloss=.715-.432*rain+.167*(stone.r-.5)+.081*tile.a;
	float value=.684+.663*tile.g+.183*tile.a+.327*(stone.r-.5)+.156*stone.b;
	float shade=mix(.27,1.,tile.b);
	vec3 finish=mix(dye*value,art_color(vec3(.421,.424,.297)),weather*.64);
	height+=.0288*(tile.r-.1875)+.00181*stone.r+.0012*weather;
	roughness=gloss;
	return finish*shade;
}
