shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define PACKED_BUILDING
#endif
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
uniform sampler2DArray drapery:source_color,repeat_disable,filter_linear_mipmap_anisotropic;
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/interior.gdshaderinc"
#include "res://scripts/glass_finish.gdshaderinc"
#include "res://scripts/stone_finish.gdshaderinc"
#ifndef PACKED_BUILDING
uniform sampler2D walnut:filter_linear_mipmap_anisotropic,repeat_enable;
#endif
#include "res://scripts/slate_finish.gdshaderinc"
uniform sampler2D pantiles:filter_linear_mipmap_anisotropic,repeat_enable;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D blade_normals : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D sward:filter_linear_mipmap_anisotropic,repeat_enable;

uniform sampler2D stucco:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D masonry:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D turf:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D plaster:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D bark:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool wet=false;
varying vec3 point;
varying vec3 local;
varying vec3 face;
varying vec3 direction;
varying flat vec4 house;
varying flat vec2 address;
varying flat float finish_id;
varying flat float supply;

void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local=VERTEX;
	direction=NORMAL;
	face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	address=floor(MODEL_MATRIX[3].xz*.043+.5);
	house=INSTANCE_CUSTOM;
	if(house.r<.02){house=vec4(.461,.642,.676,1.);}
	finish_id=round(UV.x);
	supply=city_supply(MODEL_MATRIX[3].xyz);
}

float slot(float u, float width, float aa){
	return 1.-smoothstep(max(.0,width-aa),width+aa,.5-abs(fract(u)-.5));
}

void fragment(){
	vec3 normal=normalize(face);
	vec3 from_eye=point-CAMERA_POSITION_WORLD;
	vec3 view=normalize(from_eye);
	float distance_m=length(from_eye);
	vec3 n=abs(direction);
	vec2 wall=n.x>n.z ? local.zy : local.xy;
	vec2 map=n.y>.6 ? local.xz : wall;
	float aa=max(.0001,max(length(dFdx(map)),length(dFdy(map))));
	float near=1.-smoothstep(90.,193.,distance_m);
	float night=1.-smoothstep(.02,.38,gas_sun.w);
	float rain=wet?1.:0.;
	vec3 tint=art_color(COLOR.rgb);
	vec3 glow=vec3(.0);
	float gloss=.76;
	float raised=0.;
	float relief=0.;
	float age=.34+.52*room_lottery(address+house.xy);
	float facade=step(3.94,local.z);
	float covered=facade*(1.-smoothstep(1.32,2.74,abs(local.x)))*(1.-smoothstep(2.48,2.92,local.y));
	int id=int(finish_id);
	vec3 grit=texture(stucco,map*.38).rgb;
	vec2 bump=texture(plaster,map*.38).rg*2.-1.;
	vec3 surface=mix(vec3(.48),grit,.79);
	if(id==12||id==13||id==25){
		tint=art_color(house.rgb)*(.75+grit*.49);
		if(id==13){
			float row=local.y*6.42;
			float lip=slot(row,.035,aa*4.);
			vec3 grain=building_grad(walnut,wall*vec2(.643,1.189)+vec2(.381,.712)*floor(row),dFdx(wall)*vec2(.643,1.189),dFdy(wall)*vec2(.643,1.189)).rgb;
			float detail=1.-smoothstep(.057,.18,aa);
			float ledge=pow(fract(row),6.);
			tint*=mix(1.,(1.047+.157*(grain.r-.5)-.117*grain.b)*(1.-.31*ledge-.55*lip),detail);
			raised=(.52*lip-.089)*detail;
			relief+=detail*(grain.r*.00046-grain.b*.00034);
		}
		if(id==25)gloss=.65;
		float splash=1.-smoothstep(.07,.98,local.y);
		float runs=.39+.48*splash+.13*(1.-covered);
		tint=stone_finish(tint,wall,dFdx(wall),dFdy(wall),address,age,id==13?.37:.78,runs,rain,.0,relief,gloss);
		// Obscurance cast onto the siding by the actual trim and headers.
		if(facade>.5){
			vec2 gap=abs(vec2(abs(local.x)-3.188,mod(local.y,3.023)-1.537))-vec2(1.14,.916);
			float casing=length(max(vec2(.0),gap));
			float frame=length(max(abs(local.xy-vec2(.0,1.211))-vec2(.831,1.216),vec2(.0)));
			tint*=.65+.35*smoothstep(.0,.17,min(casing,frame));
		}
		float base=1.-smoothstep(.0,.81,local.y);
		float shade=1.-smoothstep(.03,.45,3.21-local.y);
		tint*=1.-.35*base-.24*shade*(1.-step(3.19,local.y));
	}else if(id==15||id==16){
		// Align the Blender channels with the rolled caps at the eaves.
		bool across=n.x>n.z;
		vec2 roof=across ? local.zx : local.xz;
		roof.y*=across ? sign(direction.x):sign(direction.z);
		roof.y/=max(.89,n.y);
		if(id==15){
			tint=slate_finish(tint,roof,address,age,rain,relief,gloss);
		}else{
			vec2 tile_uv=roof/vec2(2.19184,2.592)+vec2(.0625,.044);
			if(n.y>.999)tile_uv=local.xz/vec2(1.9776,2.592);
			vec4 tile=texture(pantiles,tile_uv);
			vec3 kiln_marks=texture(split_slate,roof*.631+address).rgb;
			float shade=.426+.574*tile.b;
			tint*=vec3(.881,.947,1.)*(.746+tile.g*.489+.137*tile.a+.233*(kiln_marks.r-.5))*shade;
			tint=mix(tint,art_color(vec3(.43,.365,.198)),kiln_marks.g*.137);
			gloss=.659-.414*rain+.126*(tile.g-.5);
			relief+=.078*(tile.r-.1875)+.00162*kiln_marks.r;
		}
		bump*=.65;
	}else if(id==17){
		tint=texture(masonry,map*.416).rgb*1.08;
	}else if(id==18||id==26){
		vec2 margin=min(UV2,1.-UV2)*(id==26?vec2(1.21,1.038):vec2(2.03,1.54));
		vec3 film=glass_condition(wall+address,margin,rain,distance_m);
		vec3 right=cross(vec3(.0,1.,.0),normal);
		vec2 slope=vec2(dot(view,right),view.y)/max(.08,-dot(view,normal));
		float tenant=room_lottery(address+floor(local.y/3.)+house.a*59.);
		slope+=film.x;
		float lit=night*step(.195,tenant)*supply;
		vec3 lamp=mix(vec3(1.,.663,.32),vec3(.64,.822,1.),step(.794,tenant));
		vec3 room=art_color(vec3(.38,.33,.31))*lamp;
		if(distance_m<118.){
			float set_id=fract(house.a*43.);
			float wall_side=abs(direction.z)>.5 ? step(1.5,local.x)+2.*step(.5,-direction.z) : step(.0,local.z)+3.;
			float level=fract(set_id+wall_side*.293);
			float spread=clamp(aa*.39,.001,.14);
			room=suite_interior(UV2,slope*1.42,tenant,level,lamp,false,lit,spread);
			room=art_color(room);
			if(id==18){
				// Folded curtains hang 14 cm behind the window. A consistent
				// fabric on each storey, with a clear view of the room in between.
				vec2 fabric=UV2+slope*vec2(.068,.091);
				float choice=floor(4.*fract(set_id*3.748+tenant*7.4));
				float mip=clamp(log2(max(1.,aa*379.)),.0,8.);
				vec4 folds=textureLod(drapery,vec3(clamp(vec2(fabric.x,1.-fabric.y),.001,.999),choice),mip);
				float edge=min(min(fabric.x,fabric.y),min(1.-fabric.x,1.-fabric.y));
				float cover=smoothstep(-.019,.004,edge)*folds.a;
				room=mix(room,folds.rgb*mix(vec3(.513,.576,.638),vec3(.128,.151,.221)+lit*lamp*.394,night),cover);
			}
		}
		vec3 refl=normalize(reflect(view,normal)+right*film.x+vec3(.0,film.x*.37,.0));
		vec3 sky=art_color(mix(gas_horizon,gas_sky,clamp(refl.y,0.,1.)));
		if(gas_rt&&distance_m<109.)sky=trace_city(point+normal*.146,refl,.132);
		float fresnel=pow(1.-max(.0,-dot(normal,view)),3.);
		tint=vec3(.032,.049,.081);
		if(id==26){
			// Obscured reeded glass, with a warm interior after sunset.
			float flute=sin(UV2.x*364.425)*(.5+.5*cos(UV2.x*6.28));
			room=mix(art_color(vec3(.23,.34,.36)),vec3(.828,.505,.245),night*supply)*(.84+.13*flute);
			tint*=.64;
		}
		float mirror=clamp(.253+.593*fresnel-.163*lit,.0,.94);
		glow=pane_finish(mix(room*(.89+.87*lit-.54*night*(1.-lit)),sky,mirror),film,sky);
		gloss=(id==26?.26:.104)+film.y*.39;
	}else if(id==19){
		vec2 pos=point.xz;
		float blades=.5+.5*sin(pos.x*3.76);
		tint=texture(turf,pos*.367).rgb*vec3(.96,1.21,.92)*(.88+.12*blades);
		vec3 growth=texture(sward,pos*.427).rgb;
		vec3 grass=texture(sward,pos*1.576).rgb;
		tint*=mix(vec3(.86,1.14,.784),vec3(1.61,1.12,.84),growth.g);
		tint*=.47+.55*growth.r+.49*grass.b;
		float verge=min(abs(abs(local.x)-.93)+max(.0,5.82-local.z),abs(local.z-5.894)+max(.0,abs(local.x)-2.47));
		tint*=.62+.38*smoothstep(.0,.166,verge);
		tint*=.49+.51*smoothstep(.0,.95,max(abs(local.x)-5.3,abs(local.z)-4.));
		tint*=1.-.54*(1.-smoothstep(.24,.89,abs(local.z-4.58)))*smoothstep(2.19,2.53,abs(local.x));
		relief=.0087*grass.b+.0092*growth.r;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 clipped=texture(blade_normals,pos*1.316).rgb-vec3(.501,.501,.49);
		tint*=1.+clipped.b*vec3(.583,.478,.253);
		relief+=.0017*clipped.b;
#endif
	}else if(id==20){
		tint*=.67+1.16*texture(bark,map*vec2(.77,.27)).rgb;
	}else if(id==21){
		tint*=.39+1.43*texture(turf,(map+point.xy*.42)*1.25).rgb;
		tint*=.49+.62*smoothstep(.0,.53,local.y);
	}else if(id==22){
		vec2 paving=local.xz*1.6;
		float joint=max(slot(paving.x,.008,aa),slot(paving.y,.008,aa));
		float bevel=max(slot(paving.x,.02,aa),slot(paving.y,.02,aa));
		vec3 grit_stone=building_sample(mineral_map,paving*.79).rgb;
		tint*=(.49+.69*grit)*(.83+.169*room_lottery(floor(paving))+.41*(grit_stone.r-.5)-.5*grit_stone.g);
		tint*=1.-near*(.54*joint+.14*bevel);
		float wall_ao=smoothstep(4.016,4.58,local.z);
		tint*=.52+.48*wall_ao;
		vec2 gap=abs(vec2(abs(local.x)-1.962,local.z-5.292))-vec2(.155);
		tint*=.43+.57*smoothstep(.0,.233,length(max(gap,vec2(.0))));
		relief=.00123*grit_stone.r-.00174*grit_stone.g-.0047*bevel;
		gloss=.721-.57*rain;
	}else if(id==27){
		vec3 grain=building_sample(walnut,wall.yx*vec2(.62,1.32)).rgb;
		tint*=.817+.44*grain.r-.219*grain.g-.21*grain.b;
		relief=.00054*grain.r-.00043*grain.b;
		gloss=.401+.22*grain.b;
	}else if(id==28){
		float rope=sin(local.z*621.)*sin(local.x*722.);
		vec3 nap=texture(sward,map*3.).rgb;
		tint*=.53+.83*nap.b+.223*rope*(1.-smoothstep(.002,.01,aa));
		relief=.00261*nap.b;
		gloss=.941;
	}else{
		tint*=.81+.29*surface;
		gloss=id==2?.32:.61;
	}
	if(id!=18&&id!=26){
		tint*=1.-.205*covered;
		if(local.z>3.924){
			float bulb=length(vec3(abs(local.x)-1.244,(local.y-2.181)*.61,local.z-4.161));
			glow+=tint*vec3(1.,.68,.35)*night*supply*(.071+1.04*exp(-2.45*bulb));
		}
		if(wet)tint*=.79;
		vec3 tangent=normalize(cross(abs(normal.y)>.96 ? vec3(0.,0.,1.) : vec3(0.,1.,0.),normal));
		vec3 binormal=cross(normal,tangent);
		vec3 changed=normalize(normal+near*(tangent*bump.x*.22+binormal*(bump.y*.22+raised)));
		vec3 normal_view=mat3(VIEW_MATRIX)*changed;
		vec3 u=cross(dFdy(VERTEX),normal_view);
		vec3 v=cross(normal_view,dFdx(VERTEX));
		float det=dot(dFdx(VERTEX),u);
		vec3 slope=(u*dFdx(relief)+v*dFdy(relief))*sign(det)/max(abs(det),1e-9);
		NORMAL=normalize(normal_view-clamp(slope,vec3(-.244),vec3(.244))*near);
	}
	ALBEDO=tint;
	ROUGHNESS=clamp(gloss,.076,.964);
	METALLIC=id==2?.72:.0;
	EMISSION=glow;
	SPECULAR=.45;
}
