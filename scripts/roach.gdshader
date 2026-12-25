shader_type spatial;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D finish_wingcase : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
#include "res://scripts/palette.gdshaderinc"
// Two alternating tripods. Distal joints flex more than shoulders.
// INSTANCE_CUSTOM.x is the mission clock, including rest and pause.
varying flat float part;
varying vec3 bind;
void vertex() {
	float phase=INSTANCE_CUSTOM.x;
	bind=VERTEX;
	part=UV2.x;
	if (part==3.) {
		float lengthwise=smoothstep(.184,.434,-VERTEX.z);
		float extent=lengthwise*lengthwise;
		float side=sign(VERTEX.x);
		VERTEX.x+=sin(phase*.35+side*.92+lengthwise)*.064*extent;
		VERTEX.y+=cos(phase*.26+side*1.94)*.052*extent;
	} else if (part==1. || part==2.) {
		float bend=smoothstep(.063,.2,abs(VERTEX.x));
		float gait=part==1.?1.:-1.;
		VERTEX.z+=sin(phase)*gait*.045*bend;
		VERTEX.y+=max(.0,cos(phase)*gait)*.036*bend;
	}
	COLOR.rgb=art_color(COLOR.rgb);
	if (part<6.) COLOR.rgb*=mix(vec3(.76,.61,.47),vec3(1.18,1.13,.94),INSTANCE_CUSTOM.y);
}
void fragment() {
	float wing=float(part==5.);
	float gold=float(part==6.);
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	float aa=1.-smoothstep(.001,.009,fwidth(bind.x));
	float groove=sin((abs(bind.x)+.32*bind.z)*795.+1.53*sin(bind.z*18.))*wing*aa;
	float edge=smoothstep(.069,.102,abs(bind.x))*wing;
	float shield=float(part==0.)*(1.-smoothstep(.117,.133,bind.y));
	vec3 shell=COLOR.rgb*(1.-.39*edge-.38*shield);
	ALBEDO=shell*(.93+.12*groove+.32*rim);
	METALLIC=gold*.84;
	ROUGHNESS=part==4.?.18:.5-.096*wing-.165*gold+.058*groove;
	CLEARCOAT=.086+.125*wing;
	SPECULAR=.37;
	EMISSION=shell*(.062+.19*gold);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec2 wing_uv=vec2(abs(bind.x)+.168*bind.z,bind.z+bind.y*.22);
	vec3 chitin=texture(finish_wingcase,wing_uv*vec2(2.16,3.03)).rgb;
	float vein=chitin.r*wing;
	float mark=chitin.g-.48;
	float tone=aa*float(part<6.);
	ALBEDO*=1.+tone*(.36*mark-.167*vein-.251*(1.-chitin.b));
	// Let the uneven cuticle broaden the lamp reflection so it cannot
	// wipe out whole patches of wing at the close mission camera.
	CLEARCOAT*=.62+.36*chitin.g;
	CLEARCOAT_ROUGHNESS=.251+.17*chitin.b-.087*wing;
	ROUGHNESS+=tone*(.072*vein-.119*mark);
#endif
	// Broad porch softboxes reflected in the rolled rims. Garnets and
	// tourmalines use the same lobes, with a second, tinted internal face.
	if (part>=6.) {
		vec3 ray=reflect(-VIEW,NORMAL);
		float strips=pow(abs(dot(ray,normalize(vec3(.74,.26,.68)))),24.);
		float gleam=pow(abs(dot(ray,normalize(vec3(.35,-.86,.31)))),64.);
		float flash=strips+.84*gleam;
		ROUGHNESS=part==7.?.135:.254;
		CLEARCOAT=.3;
		if (part==7.) {
			ALBEDO*=.46;
			EMISSION=shell*(.33+.71*rim+1.4*ray.x*ray.x)+.71*flash;
		} else {
			ALBEDO*=.62+.26*ray.y;
			EMISSION=shell*(.093+.166*rim+.11*ray.y*ray.y)+mix(shell,vec3(1.),.42)*flash*.93;
		}
	}
}
