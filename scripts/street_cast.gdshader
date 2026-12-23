shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
render_mode diffuse_burley;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"

uniform bool wet = false;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D spar_varnish : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D sign_film : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D walnut : repeat_enable, filter_linear_mipmap_anisotropic;
OBJECT_VALUE vec3 district_tint;
OBJECT_VALUE float patina;
varying vec3 p;
varying vec3 axis;
varying flat float part;
varying float exposure;

void vertex() {
	p=VERTEX;
	axis=NORMAL;
	part=UV.x;
	exposure=UV.y;
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment() {
	vec3 n=abs(normalize(axis));
	float pixel=max(length(dFdx(p)),length(dFdy(p)));
	float detail=1.-smoothstep(.009,.035,pixel);
	float water=wet?.56+.44*max(.0,axis.y):.0;
	vec3 dye=COLOR.rgb;
	float spec=.38;
	float rough=.51;
	float metal=.0;
	vec3 glow=vec3(.0);
	// Use local metric coordinates. The brushed finish and timber grain
	// follow each object even when a wheel bumps it across the street.
	if(part>1.5 && part<3.5) {
		vec3 board=part<2.5?p:p.zyx;
		vec3 grain_axis=part<2.5?n:n.zyx;
		vec2 seed=vec2(.427*patina,.295*patina);
		vec2 uv=vec2(board.x,grain_axis.y>grain_axis.z?board.z:board.y);
		uv*=vec2(.51,1.46);
		float layer=grain_axis.y>grain_axis.z?board.y:board.z;
		uv+=seed+vec2(.91,.314)*layer;
		float wave=.003*sin(uv.x*18.+uv.y*65.)+.0019*cos(uv.y*23.-uv.x*41.);
		uv.y+=wave;
		vec3 knots=texture(walnut,uv).rgb;
		float cut=smoothstep(.798,.807,abs(board.x))*grain_axis.x;
		float rings=sin(619.*length(board.yz-vec2(.49,.014)));
		float pores=(.42*knots.g+.21*knots.b)*detail;
		float fiber=(knots.r-.5)*.71-.211*knots.g-.17*knots.b;
		float wax=.083*cut*rings*(1.-smoothstep(.001,.006,pixel));
		dye*=1.09+fiber+wax+.056*(patina-.5);
		dye*=1.-.217*water;
		rough=.561+.077*pores-.26*water-.084*knots.r;
		spec=.341+.184*water;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 spar=texture(spar_varnish,uv*vec2(1.66,1.28)).rgb;
		float rub=detail*(.55*spar.g+.26*spar.b);
		dye*=1.+.37*detail*(spar.r-.5)-.167*rub;
		rough+=.22*rub-.085*(spar.r-.5)*detail;
		spec*=1.-.21*rub;
#endif
	} else if (part>3.5 && part<5.5) {
		if(part>4.5)dye=art_color(district_tint);
		vec2 plate=vec2(n.x>n.z?p.z:p.x,p.y);
		vec3 scuff=texture(powder_coat,plate*1.89+patina).rgb;
		float grit=detail*(.235*scuff.r+.119*(scuff.b-.5));
		float back=pow(clamp(dot(NORMAL,VIEW),.0,1.),9.);
		dye*=.92-grit;
		glow=dye*(.125+.24*back)*city_supply(MODEL_MATRIX[3].xyz);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 print=texture(sign_film,plate*3.29+patina).rgb;
		float fade=detail*(.22*(print.r-.5)-.126*print.g);
		dye*=1.+fade;
		glow*=1.+fade+detail*.69*(print.b-.5)*back;
#endif
		rough=.425+.172*grit-.134*water;
		metal=.085;
	} else if (part<1.5) {
		vec2 plane=n.y>max(n.x,n.z)?p.xz:vec2(n.x>n.z?p.z:p.x,p.y);
		plane+=vec2(patina,-patina)*.771;
		float dirt=1.-smoothstep(.143,.399,p.y);
		metal=part<.5?.21:.664;
		rough=part<.5?.484:.371;
		dye=metal_finish(dye,plane,.374+.379*dirt,metal,detail,rough);
		dye*=1.-.195*dirt-.087*water;
		rough+=.119*dirt-.148*water;
	} else {
		rough=.742-.181*water;
	}
	AO=exposure;
	ALBEDO=dye*(.63+.37*exposure);
	ROUGHNESS=clamp(rough,.097,.957);
	METALLIC=metal;
	EMISSION=glow;
	SPECULAR=spec;
}
