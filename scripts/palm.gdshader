shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D cork : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D leaf_cells : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lamina : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D veins : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 wind;
uniform sampler2D pinnae : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform float gas_portrait_time;
uniform bool wet=false;
varying vec3 local;
varying flat float phase;
varying flat float leaf;
varying flat float stalk;

void vertex() {
	phase = dot(MODEL_MATRIX[3].xz,vec2(.32,.49));
	leaf = step(1.5,UV.x)-step(5.5,UV.x);
	stalk = step(3.5,UV.x)+step(7.5,UV.x);
	UV.x -= (leaf+stalk)*2.;
	local = VERTEX;
	float t=gas_portrait_time>=.0?gas_portrait_time:TIME;
	vec3 draft=vec3(wind.x,.0,wind.y);
	vec2 breeze=vec2(dot(draft,normalize(MODEL_MATRIX[0].xyz)),dot(draft,normalize(MODEL_MATRIX[2].xyz)));
	float gust=.64*sin(t*1.55+phase)+.36*sin(.84*t+phase*5.3);
	float trunk=leaf+stalk>.5?1.:smoothstep(.0,4.38,local.y);
	// The fruit, lower blade roots and trunk move around one joint.
	VERTEX.xz+=(vec2(cos(phase*6.83),sin(phase*4.7))*.187+breeze*(.088+gust*.037))*trunk;
	if (leaf>.5) {
		// Flex along the specific frond before adding flutter at free tips.
		float flex=UV2.x;
		float branch=UV2.y*6.283185;
		float sway=sin(2.33*t+phase+branch-flex*2.35);
		float tip=UV.y*(1.-stalk);
		float flutter=sin(5.28*t+phase+branch+flex*21.+tip);
		vec2 offset=local.xz-vec2(.19,.0);
		float lean=dot(offset,vec2(sin(phase),cos(phase)));
		float stretch=.056*cos(phase+lean*.46);
		VERTEX.xz+=offset*stretch+breeze*(.124*flex*flex*(.47+.53*sway)+.045*tip*flutter);
		VERTEX.y+=lean*.083+flex*(.086*sway+.061*gust)+.043*tip*tip*flutter;
	}
	COLOR.rgb = art_color(COLOR.rgb);
}

void fragment() {
	if (leaf<.5 && stalk>.5) {
		// Coir fibres follow the husk, the ring beneath the stalk is darker.
		float nut=step(1.5,stalk);
		vec2 skin=UV+vec2(phase*.137,.33);
		vec3 marks=texture(pinnae,skin*vec2(1.,.5)).rgb;
		vec3 rind=texture(bark,skin*vec2(.25,.066)).rgb;
		float end=abs(UV.y-.5);
		float strands=.884+.36*marks.r+.27*marks.g-.19*marks.b;
		float stain=1.-.48*smoothstep(.23,.48,end+.1*marks.b);
		ALBEDO=COLOR.rgb*(.783+1.87*rind.g)*strands*mix(.9,stain,nut)*(wet?.782:1.);
		BACKLIGHT=ALBEDO*.094;
		ROUGHNESS=(wet?.452:.77)-.124*nut;
		NORMAL_MAP=texture(relief,skin*vec2(.25,.066)).rgb;
		NORMAL_MAP_DEPTH=.183;
		AO=.78;
	} else if (leaf>0.5) {
		float sun = smoothstep(2.96,6.12,local.y);
		float detail = 1.0-smoothstep(0.11,0.73,fwidth(UV.x));
		float rib = 1.0-smoothstep(0.012,0.055,abs(UV.x-0.5));
		float fiber = sin(57.3*UV.x+UV.y*0.44+phase);
		vec2 fleshy = vec2(mix(0.196,0.299,UV.x),mix(0.28,0.081,UV.y));
		vec3 sample_color = texture(lamina,fleshy).rgb;
		vec3 pigment = COLOR.rgb * mix(vec3(0.63,0.78,0.88),vec3(1.05,1.07,0.90),sun);
		pigment *= 0.82+0.14*UV.y+0.15*sun+detail*(rib*0.27+fiber*0.07);
		pigment *= mix(vec3(0.91),vec3(1.13,1.19,1.07),sample_color.g);
		vec3 dry = art_color(vec3(0.59,0.43,0.19));
		vec3 blade = texture(pinnae,UV*vec2(.22,1.18)+vec2(.47*phase,.39*phase)).rgb;
		pigment *= vec3(.86,.96,.81)+vec3(.35,.21,.26)*blade.g+.15*(blade.r-.37)*detail;
		pigment = mix(pigment,dry,smoothstep(.64,.98,UV.y)*blade.b*.49);
		float fringe = smoothstep(0.78,1.0,UV.y+0.069*fiber)*(1.0-sun)*detail;
		float canopy = smoothstep(3.48,5.37,local.y);
		pigment*=mix(vec3(.68,.78,.73),vec3(1.1,1.02,.87),canopy);
		pigment = mix(pigment,dry,fringe*.57);
		vec3 shaft = mix(dry,pigment,0.66)*(0.76+0.37*sin(UV.x*3.14));
		ALBEDO = mix(pigment,shaft,stalk)*(wet?.89:1.);
		NORMAL_MAP = texture(veins,fleshy).rgb;
		#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 cells=texture(leaf_cells,vec2(UV.x,UV.y*2.6)+vec2(phase,.37*phase)).rgb-vec3(.493,.037,.615);
		ALBEDO*=1.+detail*(vec3(.39,.25,.125)*cells.r-vec3(.04,.41,.51)*cells.g+.13*cells.b);
#endif
		NORMAL_MAP_DEPTH = detail*0.212;
		BACKLIGHT = ALBEDO*vec3(.97,.809,.482)*(.54+.295*UV.y);
		AO = 0.57+0.43*smoothstep(0.17,1.85,length(local.xz));
		ROUGHNESS = (wet?.312:.553)+.146*stalk;
		SPECULAR = wet?.318:.177;
	} else {
		vec2 p = UV+vec2(fract(phase*.44),floor(phase*1.16)/11.);
		float root = smoothstep(0.0,0.68,local.y);
		float shade = smoothstep(3.2,4.76,local.y);
		ALBEDO = texture(bark,p).rgb*COLOR.rgb*vec3(1.09,1.,.877)*(.63+.445*root-.239*shade)*(wet?.671:1.);
		NORMAL_MAP = texture(relief,p).rgb;
		#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 grain=texture(cork,p*vec2(1.64,2.47)).rgb-vec3(.435,.504,.134);
		ALBEDO*=1.+.381*grain.g-.272*grain.r+vec3(.09,.19,.039)*grain.b;
		NORMAL_MAP.xy+=vec2(grain.g,-grain.r)*.12;
#endif
		NORMAL_MAP_DEPTH = 0.92;
		ROUGHNESS = wet?.653:.89;
		AO = 0.56+0.43*root-shade*0.17;
	}
}
