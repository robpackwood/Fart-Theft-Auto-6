shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/hull_motion.gdshaderinc"
OBJECT_VALUE int movement = 0;
OBJECT_VALUE int registry = 0;
OBJECT_VALUE vec4 enamel : source_color = vec4(1.);
uniform sampler2D names : repeat_disable, filter_linear_mipmap;
uniform bool storm=false;
varying vec3 at;
varying vec3 face;
varying flat int finish;

void vertex(){
	finish=int(UV2.x+.5);
	at=VERTEX;
	face=NORMAL;
	COLOR.rgb=art_color(COLOR.rgb);
	float seconds=tide_clock(TIME);
	bool big=movement==4;
	if(finish==10){
		float reach=clamp(((big?2.32:-3.03)-at.x)/1.28,0.,1.);
		float billow=reach*10.-seconds*9.+float(registry);
		VERTEX.z+=reach*(.164*sin(billow)+.11*sin(billow*.52+at.y*2.));
		VERTEX.y+=reach*.086*cos(billow*.67);
	}
	if(finish==11){
		float a=seconds*2.224+float(registry);
		mat2 turn=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		vec2 pivot=vec2(big?3.36:-1.99,0.);
		VERTEX.xz=pivot+turn*(at.xz-pivot);
		NORMAL.xz=turn*NORMAL.xz;
	}
	if(finish==17){
		// Look along the channel from the fitted seat at the wheel.
		vec2 neck=big?vec2(3.82,.02):vec2(1.284,-.357);
		float a=.42*sin(seconds*.83+float(registry))+.11*sin(seconds*1.74);
		mat2 turn=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		VERTEX.xz=neck+turn*(at.xz-neck);
		NORMAL.xz=turn*NORMAL.xz;
	}
	float heave;
	mat3 axis=boat_pose(MODEL_MATRIX,movement,seconds,1.,heave);
	VERTEX=axis*VERTEX+vec3(0.,heave,0.);
	NORMAL=axis*NORMAL;
	if(finish==2)COLOR.rgb*=enamel.rgb;
}

float sign_at(vec2 pos,vec2 size,float line,float span){
	vec2 uv=pos/size;
	if(max(abs(uv.x),abs(uv.y))>.5)return 0.;
	float mip=clamp(log2(max(1.,span*1024./size.x)),0.,5.);
	return textureLod(names,(vec2(.5,.5+line)+uv)*vec2(1.,.05),mip).r;
}


void fragment(){
	bool big=movement==4;
	float span=length(fwidth(at));
	vec2 surface=abs(face.y)>.76?at.xz:vec2(abs(face.x)>.7?at.z:at.x,-at.y);
	float wave=1.-smoothstep(.13,1.21,at.y);
	vec3 body=COLOR.rgb;
	float wet=storm?.96:wave*.68;
	float light=gas_sun.w;
	float detail=1.-smoothstep(.021,.081,span);
	float rough=.48;
	float metal=.0;
	vec3 glow=vec3(.0);
	vec3 ray=normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL));
	vec3 sky=art_color(mix(gas_horizon,gas_sky,smoothstep(0.,.57,ray.y)));
	float graz=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	if(finish==1 || finish==2 || finish==11){
		float splash=min(1.,wave+mineral_field(surface*vec2(4.88,.72))*.14);
		body*=1.-splash*.183;
		if(span<.31){
			float hull=big?10.8:6.5;
			if(finish==2 && at.y<1.53){
				float letters=0.;
				if(at.x<-hull*.91 && abs(face.x)>.84){
					letters=sign_at(vec2(at.z,(big?.932:.698)-at.y),big?vec2(3.44,.381):vec2(2.364,.246),float(registry),span);
					if(big)letters+=sign_at(vec2(at.z,.587-at.y),vec2(2.52,.245),18.,span);
				}else if(at.x>.22*hull){
					letters=sign_at(vec2((at.x-(big?.606:.584)*hull)*sign(at.z),(big?.91:.668)-at.y),big?vec2(4.82,.517):vec2(2.954,.334),float(registry),span);
				}
				vec3 paint=dot(enamel.rgb,vec3(.26,.65,.09))>.48?art_color(vec3(.064,.114,.161)):art_color(vec3(1.,.96,.84));
				body=mix(body,paint,letters);
			} else if(big && at.y>4.26 && at.y<4.96 && abs(face.z)>.84){
				float letters=sign_at(vec2((at.x-1.652)*sign(at.z),4.51-at.y),vec2(4.42,.446),19.,span);
				body=mix(body,art_color(vec3(.056,.114,.19)),letters);
			}
		}
		rough=.341+splash*.117;
		CLEARCOAT=.61;
		CLEARCOAT_ROUGHNESS=.17;
		glow=sky*(.026+.137*graz);
	}else if(finish==3){
		metal=.78;
		rough=.234;
		glow=sky*body*mix(.123,.379,graz);
	}else if(finish==6){
		glow=sky*(.091+.316*graz);
		if(big && at.y>2.36)glow+=art_color(vec3(.98,.645,.24))*.194*(1.-light);
		rough=.12;
		metal=.52;
	}else if(finish==7){
		float split=1.-smoothstep(.0,.085,span);
		float rib=abs(fract(surface.y*8.)-.5);
		float fibre=mineral_field(surface*vec2(1.7,62.));
		body*=1.+.39*detail*(fibre-.5)-.69*split*(1.-smoothstep(.0,.043,rib));
		rough=.55;
	}else if(finish==8){
		glow=body*(1.72-1.33*light);
		rough=.192;
	}else if(finish>=13){
		// Warm ceiling baffles and cool plotter in the bridge. Visibility
		// through the opposite pane comes from the actual hull openings.
		bool saloon=big && at.y<4.;
		float h=saloon?at.y-2.67:(big?at.y-4.82:at.y-1.81);
		float line=saloon?.735:(big?1.078:.785);
		float near=abs(abs(at.z)-line);
		float beam=1./(1.+near*near*3.61+1.88*max(0.,1.-h));
		vec3 bulb=art_color(vec3(1.,.733,.447));
		if(finish==15)glow=bulb*(1.88-.94*light);
		else if(finish==18){
			float grid=.53+.32*step(.46,fract(at.y*47.));
			glow=body*grid*(1.53-.97*light);
		}else{
			float pulse=.88+.12*sin(.72*at.x+float(registry));
			float down=.53+.47*max(.0,(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y);
			vec3 lamp=bulb*(.905+5.73*beam)*pulse*down;
			glow=body*(vec3(.157,.188,.234)*light+lamp*(1.-.848*light));
			if(finish>=16){
				float radar=.16/(1.+4.43*abs(at.x-(big?4.61:2.08)));
				glow+=body*vec3(.314,.694,.8)*radar;
			}
		}
		rough=.662;
	}else{
		rough=finish==4?.673:.865;
	}
	ALBEDO=body;
	EMISSION=glow;
	ROUGHNESS=mix(rough,rough*.61,wet);
	METALLIC=metal;
}
