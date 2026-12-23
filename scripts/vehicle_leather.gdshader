shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D seat_vents : filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D hide_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform bool touring = false;
varying vec3 pos;

void vertex() {
	pos = VERTEX;
}

void fragment() {
	vec2 uv = vec2(pos.x+pos.z*0.49,pos.y+pos.z*0.38)*2.5;
	vec3 leather = texture(hide_map,uv).rgb;
	vec3 grain = texture(relief,uv).rgb;
	vec2 seat = vec2(abs(pos.x)-0.434,pos.y);
	float central = 1.0-smoothstep(0.125,0.141,abs(seat.x));
	float inset = smoothstep(0.7,0.72,pos.y)*(1.0-smoothstep(1.036,1.05,pos.y))*central;
	vec2 diamonds = vec2(seat.x*1.6+seat.y,seat.x*1.6-seat.y)*10.0;
	float stitch = min(abs(fract(diamonds.x)-0.5),abs(fract(diamonds.y)-0.5));
	float resolved=1.-smoothstep(.087,.57,max(fwidth(diamonds.x),fwidth(diamonds.y)));
	float seam = mix(.164,1.0-smoothstep(0.019,0.073,stitch),resolved);
	float seats = smoothstep(-0.889,-0.67,pos.z);
	ALBEDO = mix(art_color(vec3(0.10,0.12,0.14)),leather*vec3(0.85,0.88,0.95),seats);
	if (touring) {
		ALBEDO = art_color(COLOR.rgb);
		inset *= .56;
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
	ROUGHNESS = clamp(0.43+grain.y*0.3+seam*0.16*inset,0.24,0.96);
}
