shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"

uniform sampler2D masonry : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
#include "res://scripts/hull_motion.gdshaderinc"
OBJECT_VALUE int movement = 0;
OBJECT_VALUE float draft_gain = 1.;
uniform bool storm=false;
varying vec3 at;
varying vec3 face;

void vertex() {
	COLOR.rgb = art_color(COLOR.rgb);
	float seed = MODEL_MATRIX[3].x*0.341 + MODEL_MATRIX[3].z*0.057;
	at = VERTEX;
	face = NORMAL;
	if (movement == 1) {
		float angle = seed + TIME * (0.813 + 0.094*sin(seed));
		mat2 turn = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
		VERTEX.xy = turn*VERTEX.xy;
		NORMAL.xy = turn*NORMAL.xy;
	} else if (movement >= 2) {
		float heave;
		mat3 axis=boat_pose(MODEL_MATRIX,movement,tide_clock(TIME),draft_gain,heave);
		VERTEX=axis*VERTEX+vec3(0.,heave,0.);
		NORMAL=axis*NORMAL;
	}
}

void fragment() {
	// Project the cylindrical tower in continuous courses. Metal trim
	// and teak decks are sampled on the dominant local face instead.
	vec2 p = vec2(abs(face.x)>0.62 ? at.z : at.x,-at.y);
	if (abs(face.y)>0.72) {
		p = at.xz;
	}
	float wood = aggregate_relief(plate,p*0.61);
	float mortar = aggregate_relief(masonry,p*0.56);
	float salt = mineral_field(p*vec2(3.7,0.61));
	float stain = smoothstep(0.59,0.94,salt)*0.16;
	float splash = 1.0-smoothstep(-0.15,2.33,at.y);
	float tint = 1.0 - stain - splash*0.18;
	ALBEDO = COLOR.rgb*tint;
	ROUGHNESS = 0.75;
	if (COLOR.a < 0.1) {
		// Sweeping Fresnel lens and its horizontal glass prisms.
		vec3 look = normalize(mat3(INV_VIEW_MATRIX)*VIEW);
		float beam = pow(max(0.0,dot(look.xz,vec2(cos(TIME*0.96),sin(TIME*0.96)))),11.0);
		float prism = 0.79+0.21*cos(at.y*54.0);
		ALBEDO *= 0.64;
		EMISSION = COLOR.rgb*prism*(0.78-0.53*gas_sun.w+beam*3.2);
		ROUGHNESS = 0.17;
	} else if (COLOR.a < 0.34) {
		EMISSION = COLOR.rgb*(1.42-1.16*gas_sun.w);
	} else if (COLOR.a < 0.55) {
		ROUGHNESS = 0.17;
		METALLIC = 0.36;
		EMISSION = mix(art_color(vec3(0.95,0.62,0.28))*0.59, COLOR.rgb*0.24,gas_sun.w);
	} else if (COLOR.a < 0.76) {
		ALBEDO *= 1.01+wood*0.84;
		ROUGHNESS = 0.41+wood*0.23;
		METALLIC = 0.29;
	} else {
		ALBEDO *= 1.0 + mortar * 1.29;
		ROUGHNESS = 0.72 + mortar*0.16;
		if (movement == 0 && abs(face.y)<0.25 && at.y>1.413 && at.y<23.09) {
			float courses = at.y/0.274;
			float joint = (1.0-smoothstep(0.016,0.074,abs(fract(courses)-0.5))) *
				(1.0-smoothstep(0.075,0.31,fwidth(courses)));
			ALBEDO *= 1.0-joint*0.14;
		}
	}
}
