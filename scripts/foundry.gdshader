shader_type spatial;
#include "res://scripts/surface_grain.gdshaderinc"

// Blender casts carry the casting's pigment and roughness. The second
// map contains local X/Z normals, occlusion and height, all linear.
uniform sampler2D mould_sand : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D casting : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : repeat_disable, filter_linear_mipmap_anisotropic;
uniform bool wet = false;
uniform bool crossing = false;
uniform bool inlet = false;
varying vec2 point;
varying float face;
varying flat float age;

void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
	face = max(0.,NORMAL.y);
	age = mineral_hash(floor(MODEL_MATRIX[3].xz/23.0));
}

void fragment() {
	vec4 coated = texture(casting,UV);
	vec4 field = texture(relief,UV);
	float nearby = 1.-smoothstep(.008,.046,max(length(dFdx(point)),length(dFdy(point))));
	float salt = mineral_field(point*10.6);
	float low = 1.-smoothstep(.21,.69,field.a);
	float oxides = smoothstep(.52,.92,salt+.26*age+.09*low);
	float rubbed = smoothstep(.44,.82,field.a);
	float opening = inlet ? 1.-smoothstep(.26,.41,field.a) : 0.;
	// Exposure on the domes and plate tops smooths the sand texture. The
	// casting is fixed in world space even where its geometry is instanced.
	vec3 sand=texture(mould_sand,point*3.17+vec2(age,.25*age)).rgb;
	float pitting=nearby*sand.r*(.94-.63*rubbed);
	oxides=clamp(oxides+nearby*(.37*sand.b-.076)*(1.-rubbed*.48),.0,1.);
	vec3 dye = coated.rgb*(1.-.266*pitting+.27*nearby*(sand.g-.5));
	if (crossing) {
		dye *= vec3(1.,.95,.91)*(.86+.16*age+.16*salt);
		dye = mix(dye,vec3(.16,.124,.077),.37*oxides);
	} else {
		dye *= mix(vec3(1.04,1.05,1.09),vec3(1.26,.77,.52),oxides*.73);
	}
	float runoff = 0.;
	if (wet && inlet) {
		float ripple = sin(43.*abs(UV.y-.5)+11.*UV.x+TIME*5.);
		runoff = smoothstep(.62,1.,ripple)*smoothstep(.1,.78,salt);
	}
	float moisture = wet ? .84+.16*low : 0.;
	ALBEDO = dye*(1.-.29*moisture)*(.54+.46*face);
	ALBEDO += vec3(.014,.026,.035)*runoff;
	AO = field.b*(1.-pitting*.21);
	METALLIC = crossing ? .012 : (.46+.21*rubbed)*(1.-oxides*.68)*(1.-opening);
	ROUGHNESS = clamp(coated.a+.189*pitting+.09*(salt-.5)-moisture*(.28+.08*low)-.09*runoff,.18,.97);
	// Project the local surface perturbation separately for each of the
	// four pad directions. Never flatten the real side walls of the grate.
	vec2 slope = (field.rg*2.-1.)*nearby*face*(1.-.22*moisture);
	vec3 bump = mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*vec3(slope.x,0.,slope.y);
	NORMAL = normalize(NORMAL+bump*1.24);
}
