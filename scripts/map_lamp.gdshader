shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
uniform vec2 illumination=vec2(.0);
void fragment(){
	vec3 paint=art_color(COLOR.rgb);
	float opal=step(5.5,UV2.x);
	float ridge=step(4.5,UV2.x)-opal;
	float silver=step(2.5,UV2.x)*(1.-step(3.5,UV2.x));
	ALBEDO=paint*mix(.54,1.,COLOR.a);
	ROUGHNESS=.48-.237*silver-.2*opal;
	METALLIC=.72*silver;
	EMISSION=vec3(1.,.776,.46)*illumination.x*(1.68*opal+.73*ridge);
	EMISSION+=vec3(.12,.58,.87)*silver*illumination.y*.097;
}
