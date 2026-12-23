shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D seat_vents : filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform sampler2D fabric_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int fabric = 0;
uniform vec4 accent : source_color = vec4(0.);
global uniform vec4 gas_sun;
varying vec3 pos;

void vertex() {
	pos = VERTEX;
}

void fragment() {
	vec2 uv = vec2(pos.x+pos.z*0.49,pos.y+pos.z*0.38)*2.5;
	vec3 fibre=texture(fabric_map,uv*.74).rgb;
	vec3 grain = texture(relief,uv).rgb;
	vec2 seat = vec2(abs(pos.x)-0.434,pos.y);
	float central = 1.0-smoothstep(0.125,0.141,abs(seat.x));
	float inset = smoothstep(0.7,0.72,pos.y)*(1.0-smoothstep(1.036,1.05,pos.y))*central;
	vec2 diamonds = vec2(seat.x*1.6+seat.y,seat.x*1.6-seat.y)*10.0;
	float stitch = min(abs(fract(diamonds.x)-0.5),abs(fract(diamonds.y)-0.5));
	float resolved=1.-smoothstep(.087,.57,max(fwidth(diamonds.x),fwidth(diamonds.y)));
	float seam = mix(.164,1.0-smoothstep(0.019,0.073,stitch),resolved);
	float seats = smoothstep(-0.889,-0.67,pos.z);
	ALBEDO = art_color(COLOR.rgb);
	inset *= .56;
	float nap_mask = seats*smoothstep(.53,.66,pos.y);
	if(fabric>0){
		float variation = clamp(fibre.r*1.94-.77,-.36,.51);
		if(fabric==2) {
			// Abraded vinyl. The upper edge and the crease by the thigh
			// wear first, with dark breaks in the bleached surface.
			float edge=smoothstep(.072,.181,abs(seat.x));
			float bleached=smoothstep(.18,.349,variation+edge*.17+.42*(grain.y-.5));
			ALBEDO=mix(ALBEDO,art_color(vec3(.64,.441,.313)),nap_mask*.62*bleached);
			ALBEDO*=1.+nap_mask*(.53*variation-.22*seam*resolved);
		}else{
			ALBEDO*=1.+variation*nap_mask*(fabric==1?.31:.67);
		}
		inset*=fabric==3?.11:.37;
	}
	ALBEDO *= 0.90+(grain.x-0.50)*0.45+inset*(0.30-seam*0.63);
	float thread = seam*inset*seats;
	float nap = 1.-smoothstep(.0006,.0036,fwidth(pos.y));
	float dash = .5+.5*cos(793.*(pos.y+.07*seat.x));
	ALBEDO += vec3(.23,.121,.048)*thread*dash*nap;
	// Padded leather rises between the stitch lines.
	float bolster=1.-smoothstep(.002,.008+min(.02,fwidth(seat.x)),abs(abs(seat.x)-.147));
	bolster*=seats*smoothstep(.65,.74,pos.y)*(1.-smoothstep(1.01,1.07,pos.y))*resolved;
	float h=.0034*smoothstep(.0,.41,stitch)*inset*seats*resolved+.0018*bolster;
	ALBEDO*=.75+.25*smoothstep(.43,.88,pos.y);
	ALBEDO+=vec3(.061,.036,.017)*bolster;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Keep the punctures in the centres of the upholstered panels,
	// leaving a solid strip of leather at the double-stitched edges.
	vec3 holes=texture(seat_vents,seat*11.7).rgb;
	float vent=inset*seats*(1.-seam)*nap;
	h+=.0008*(holes.b-.92)*vent;
	ALBEDO*=1.+vent*(.68*(holes.b-.89)-.09*length(holes.rg-.5));
#endif
	vec3 u=cross(dFdy(VERTEX),NORMAL),v=cross(NORMAL,dFdx(VERTEX));
	float det=dot(dFdx(VERTEX),u);
	NORMAL=normalize(NORMAL-(dFdx(h)*u+dFdy(h)*v)*sign(det)/max(1.e-9,abs(det)));
	float textile = fabric==1 || fabric>=3 ? 1.:0.;
	float alloy = smoothstep(.52,.79,COLOR.g)*(1.-smoothstep(.069,.136,abs(COLOR.b-COLOR.r)));
	METALLIC=.73*alloy;
	ROUGHNESS = clamp(.43+grain.y*.3+seam*.16*inset+.19*textile*nap_mask-.32*alloy,.19,.94);
	// Faint ambient light bounced from the instrument panel and the
	// headliner. Keep the shoulders visible behind dark side glass.
	float night=1.-smoothstep(.07,.84,gas_sun.w);
	float console=1.-smoothstep(.19,1.46,length((pos-vec3(.0,.884,-.881))*vec3(.74,1.,.735)));
	EMISSION=ALBEDO*(.095+.177*night+accent.rgb*(.246+.352*night)*console);
}
