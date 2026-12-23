shader_type spatial;
render_mode diffuse_burley;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D crust_detail : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform bool night;
uniform bool wet;
varying vec3 p;
varying flat float coat;
varying float shade;

void vertex() {
	p=VERTEX;
	COLOR.rgb=art_color(COLOR.rgb);
	coat=UV.x;
	shade=UV.y;
}

void fragment() {
	float size=max(length(dFdx(p)),length(dFdy(p)));
	float detail=1.-smoothstep(.009,.047,size);
	vec3 tint=COLOR.rgb;
	float rough=.438;
	float metal=.0;
	vec3 glow=vec3(.0);
	float lamp=city_supply(MODEL_MATRIX[3].xyz)*(night?1.:.0);
	vec2 plane=p.xz+vec2(.738,-.571)*p.y;
	if (coat>7.5) {
		rough=.17;
		glow=tint*(lamp*1.67+.083);
	} else if (coat<1.5) {
		metal=coat<.5?.216:.759;
		tint=metal_finish(tint,plane,.43,metal,detail,rough);
	} else {
		// Weathered translucent enamel over a moulded fibreglass sign.
		float broad=mineral_field(plane*4.36)-.5;
		float fleck=(mineral_field(plane*78.)-.5)*(1.-smoothstep(.005,.018,size));
		float grit=texture(powder_coat,plane*.521).b-.5;
		if (coat<2.5) {
			// A baked brown gradient across the bun with paler rolled edges.
			float h=p.y<.0?(-p.y-.621)*2.2:(p.y-.229)*1.82;
			float tan_line=smoothstep(.04,.741,h+broad*.197);
			tint=mix(vec3(.996,.627,.252),vec3(.642,.193,.044),tan_line);
			tint*=1.+.19*broad+.29*fleck;
			rough=.394;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
			vec3 toast=texture(crust_detail,plane*.492).rgb;
			tint*=1.+.276*(toast.g-.5)-.218*toast.r;
			rough+=.124*toast.b;
#endif
		} else if (coat>6.5) {
			tint*=.86+.59*broad+.666*fleck;
			rough=.589;
		} else if (coat>3.5) {
			tint*=1.+.23*broad+.089*fleck;
			rough=.317;
		}
		tint*=1.+.331*grit*detail;
		rough+=.107*fleck+.091*grit;
		glow=tint*(.039+lamp*.446)*(.71+.29*shade);
	}
	AO=shade;
	ALBEDO=tint*(.61+.39*shade)*(wet?.911:1.);
	EMISSION=glow;
	ROUGHNESS=clamp(rough-(wet?.127:.0),.074,.87);
	METALLIC=metal;
}
