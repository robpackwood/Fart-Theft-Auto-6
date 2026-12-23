// Blender roofing sample in real metres. The lap and its runoff channel
// stay aligned across the sheet, whether it covers a shop or a tower.
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D roof_stone:repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D cap_sheet:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grit:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
vec3 mineral_roof(vec3 paint,vec2 p,vec2 dx,vec2 dy,float edge,float rain,
		inout float height_m,inout float rough,out float water){
	float close=1.-smoothstep(.043,.183,max(length(dx),length(dy)));
	vec4 sample_m=textureGrad(cap_sheet,p/4.32,dx/4.32,dy/4.32);
	float lap=sample_m.a;
	float depth=sample_m.b;
	float stones=.0;
	if(close>.0)stones=(textureGrad(grit,p*1.381,dx*1.381,dy*1.381).r-.147)*close;
	float absorb=sample_m.g-.441;
	float bitumen=clamp(.921*lap+.661*edge,.0,1.);
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	if(close>.0){
		vec3 chips=textureGrad(roof_stone,p*.461,dx*.461,dy*.461).rgb;
		float patch=chips.g*.71*close;
		stones+=close*((chips.r-.551)*.243+(chips.b-.504)*.205);
		bitumen=mix(bitumen,.937,patch);
	}
#endif
	float wet_bed=depth*.635+sample_m.r*(-.458)+.203;
	water=rain*smoothstep(.456,.631,wet_bed)*(1.-.48*bitumen);
	float shade=clamp(.57+1.219*sample_m.g+.736*stones-.121*depth,.381,1.56);
	vec3 skin=paint*shade;
	skin=mix(skin,vec3(.033,.029,.025)+.017*absorb,bitumen);
	skin=mix(skin,skin*vec3(.796,.841,.922)+vec3(.014,.017,.024),water);
	height_m=(.028*(sample_m.r-.5)+.00184*absorb+.0033*stones)*(1.-.958*water);
	rough=mix(.814-.274*bitumen+.125*absorb-.168*rain,.144,water);
	return skin;
}
