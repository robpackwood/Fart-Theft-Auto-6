shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"

uniform sampler2D masonry : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
#include "res://scripts/swell.gdshaderinc"
OBJECT_VALUE int movement = 0;
OBJECT_VALUE float draft_gain = 1.;
uniform bool storm=false;
uniform sampler2D names : repeat_disable, filter_linear_mipmap;
OBJECT_VALUE int registry = 0;
OBJECT_VALUE vec4 enamel : source_color = vec4(1.);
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
		vec2 p=MODEL_MATRIX[3].xz;
		vec2 orbit;
		float crest;
		vec3 field=offshore_swell(p,tide_clock(TIME),offshore_gain()*draft_gain,.12,orbit,crest);
		vec2 length_axis=normalize(MODEL_MATRIX[0].xz);
		vec2 beam_axis=normalize(MODEL_MATRIX[2].xz);
		float pitch=dot(field.xy,length_axis)*(movement==4?.42:.75);
		float roll=dot(field.xy,beam_axis)*.81;
		if (movement==3) pitch+=.026;
		vec3 x=normalize(vec3(1.,pitch,0.));
		vec3 z=normalize(vec3(0.,roll,1.));
		vec3 y=normalize(cross(z,x));
		mat3 axis=mat3(x,y,cross(x,y));
		if(movement>=3 && COLOR.a>.58 && COLOR.a<.618){
			float reach=clamp(((movement==4?2.32:-3.03)-at.x)/1.28,0.,1.);
			float billow=reach*10.-TIME*9.+float(registry);
			VERTEX.z+=reach*(.164*sin(billow)+.11*sin(billow*.52+at.y*2.));
			VERTEX.y+=reach*.086*cos(billow*.67);
		}
		VERTEX=axis*VERTEX;
		NORMAL=axis*NORMAL;
		VERTEX.y+=(field.z-.09)/max(.1,length(MODEL_MATRIX[1].xyz));
		if (movement>=3 && COLOR.a>.89 && COLOR.a<.95)COLOR.rgb=enamel.rgb;
	}
}

float sign_at(vec2 pos,vec2 size,float line,float span){
	vec2 uv=pos/size;
	if(max(abs(uv.x),abs(uv.y))>.5)return 0.;
	float mip=clamp(log2(max(1.,span*1024./size.x)),0.,5.);
	return textureLod(names,(vec2(.5,.5+line)+uv)*vec2(1.,.05),mip).r;
}

void fragment() {
	float span=length(fwidth(at));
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
		if(movement>=3 && at.y>1.58 && abs(face.y)<.72){
			vec3 ray=normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL));
			vec3 outdoors=art_color(mix(gas_horizon,gas_sky,smoothstep(.0,.57,ray.y)));
			float x=abs(face.z)>.58?at.x:at.z;
			float row=movement==4?(at.y>4.?4.92:2.68):1.8;
			float h=(at.y-row)*(movement==4?.78:1.02);
			float pane=room_lottery(vec2(floor(x*.8),row+float(registry)));
			float seat=smoothstep(.15,.29,h-.087*sin(x*5.+float(registry)));
			float veil=.58+.32*pane+.17*seat-.17*step(.89,h);
			vec3 cabin=mix(vec3(1.,.49,.18),vec3(1.,.79,.46),pane);
			float graz=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
			EMISSION=mix(art_color(cabin)*.98*veil*(.47+.53*seat),outdoors*(.15+.44*graz)*veil,gas_sun.w);
			ROUGHNESS=.095;
		}
	} else if (COLOR.a < 0.76) {
		ALBEDO *= 1.01+wood*0.84;
		ROUGHNESS = 0.41+wood*0.23;
		METALLIC = 0.29;
	} else {
		if(movement>=3){
			ALBEDO *= 1.+mortar*.32;
			bool big=movement==4;
			float hull=big?10.8:6.5;
			if(COLOR.a>.89 && COLOR.a<.95 && at.y<1.51 && span<.3){
				float letters=0.;
				if(at.x<-hull*.91 && abs(face.x)>.84){
					letters=sign_at(vec2(at.z,(big?.913:.723)-at.y),big?vec2(3.95,.407):vec2(2.67,.265),float(registry),span);
					if(big)letters+=sign_at(vec2(at.z,.573-at.y),vec2(2.52,.245),18.,span);
				}else if(at.x>.22*hull){
					letters=sign_at(vec2((at.x-(big?.616:.57)*hull)*sign(at.z),(big?.803:.624)-at.y),big?vec2(4.82,.517):vec2(3.52,.38),float(registry),span);
				}
				vec3 paint=dot(enamel.rgb,vec3(.26,.65,.09))>.48?art_color(vec3(.064,.114,.161)):art_color(vec3(1.,.96,.84));
				ALBEDO=mix(ALBEDO,paint,letters);
			} else if(big && at.y>4.26 && at.y<4.96 && abs(face.z)>.84){
				float letters=sign_at(vec2((at.x-2.25)*sign(at.z),4.55-at.y),vec2(4.42,.446),19.,span);
				ALBEDO=mix(ALBEDO,art_color(vec3(.056,.114,.19)),letters);
			}
			ROUGHNESS = .28+mortar*.16;
			CLEARCOAT = .59;
			CLEARCOAT_ROUGHNESS = .17;
		} else {
			ALBEDO *= 1.0 + mortar * 1.29;
			ROUGHNESS = 0.72 + mortar*0.16;
		}
		if (movement == 0 && abs(face.y)<0.25 && at.y>1.413 && at.y<23.09) {
			float courses = at.y/0.274;
			float joint = (1.0-smoothstep(0.016,0.074,abs(fract(courses)-0.5))) *
				(1.0-smoothstep(0.075,0.31,fwidth(courses)));
			ALBEDO *= 1.0-joint*0.14;
		}
	}
}
