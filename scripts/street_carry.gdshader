shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
varying vec3 local;
varying flat float part;

void vertex(){
	local=VERTEX;
	part=UV2.x;
}

void fragment(){
	vec3 pigment=art_color(COLOR.rgb);
	float rough=.74;
	float metal=.0;
	vec3 light=vec3(.0);
	if(part==7. || part==1. || part==8.){
		// Canvas, cup sleeve and leather. Stop resolving individual ribs
		// before they can turn into crawling bands at street distance.
		vec2 uv=vec2(local.x+local.z,local.y);
		if(part==1.)uv=vec2(atan(local.z,local.x+.00001)*.035,local.y);
		vec2 density=uv*(part==1.?vec2(380.,110.):vec2(510.,426.));
		vec2 ribs=sin(density*6.283185)*(1.-smoothstep(vec2(.13),vec2(.54),fwidth(density)));
		pigment*=1.+dot(ribs,vec2(.081,.041));
		rough=part==8.?.48:.83;
	}else if(part==3.){
		rough=.37;
	}else if(part==4. || part==5.){
		rough=part==4.?.246:.087;
		metal=part==4.?.77:.27;
	}else if(part==6. || part==10.){
		rough=.154;
		light=pigment*(part==10.?1.44:.69);
	}else if(part==9.){
		rough=.58;
		pigment*=.931+.069*sin(local.y*76.+local.x*181.);
	}
	ALBEDO=pigment;
	EMISSION=light;
	METALLIC=metal;
	ROUGHNESS=rough;
}
