shader_type spatial;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D finish_sash : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/glass_finish.gdshaderinc"
#include "res://scripts/coastal_reflection.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/interior.gdshaderinc"

uniform sampler2D walnut:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D brick:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D stone:repeat_enable,filter_linear_mipmap_anisotropic;
uniform bool wet=false;
varying vec3 local;
varying vec3 axis;
varying vec3 world;
varying vec3 window_view;
varying flat vec2 lot;
varying flat float electricity;

void vertex(){
	axis=abs(NORMAL);
	local=VERTEX;
	world=(MODEL_MATRIX*vec4(local,1.)).xyz;
	window_view=transpose(mat3(MODEL_MATRIX))*(CAMERA_POSITION_WORLD-world);
	lot=MODEL_MATRIX[3].xz;
	electricity=city_supply(MODEL_MATRIX[3].xyz);
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment(){
	vec2 plane=axis.x>axis.z ? local.zy : local.xy;
	if(axis.y>.7)plane=local.xz;
	float width=max(length(dFdx(local)),length(dFdy(local)));
	float crisp=1.-smoothstep(.009,.047,width);
	float night=1.-smoothstep(.019,.36,gas_sun.w);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	float rain=wet?1.:0.;
	vec3 dye=COLOR.rgb;
	float metal=.0;
	float rough=.614;
	vec3 glow=vec3(.0);
	float part=round(UV.x);
	if(part==5.){
		vec2 pane=local.xy-vec2(.0,.675);
		vec3 film=glass_condition(local.xy+lot,.5*vec2(.857,.765)-abs(pane),rain,length(VERTEX));
		ray.xz+=vec2(.97,.49)*film.x;
		float tenant=room_lottery(floor(lot*1.85));
		float lights=step(.29,tenant)*night*electricity;
		vec3 glass=art_color(coastal_glass(world,ray,gas_sun.w<.68 && night<.1,night>.5,wet));
		vec3 lamp=mix(vec3(.916,.607,.328),vec3(.733,.821,.963),step(.8,tenant));
		vec3 inside=vec3(.119,.085,.053)+lamp*lights*.412;
		if(length(VERTEX)<84.){
			vec2 towards=-window_view.xy/max(.29,window_view.z);
			vec2 start=vec2(.5,.48)+pane*vec2(.724,.634)+vec2(film.x);
			vec3 suite=suite_interior(start,towards*.871,tenant,fract(tenant*9.15),lamp,false,lights,clamp(.64*width,.001,.213));
			inside=art_color(suite)*(.86+.512*lights);
		}
		float rim=pow(1.-clamp(dot(normalize(NORMAL),VIEW),.0,1.),2.);
		glow=pane_finish(mix(inside,glass,clamp(.342-.129*lights+.58*rim,.0,.95)),film,glass);
		dye*=.22;
		rough=.158+.19*film.y;
	}else if(part<1.5){
		metal=part>.5?.78:.29;
		rough=.455-.149*metal;
		dye=metal_finish(dye,plane,.37,metal,crisp,rough);
		float light=pow(max(.0,dot(normalize(gas_sun.xyz),ray)),78.)*gas_sun.w;
		glow=(vec3(.118,.181,.24)*smoothstep(.0,.47,ray.y)+light)*metal*(.028+.634*gas_sun.w);
	}else if(part==2.){
		bool rail=abs(local.x)<.412 && (local.y<.322 || local.y>1.032 || abs(local.y-.748)<.03);
		vec3 grain=texture(walnut,(rail?plane:plane.yx)*vec2(.81,1.81)).rgb;
		dye*=.902+.342*grain.r-.168*grain.b;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 varnish=texture(finish_sash,(rail?plane:plane.yx)*2.1+lot*.173).rgb;
		float chips=varnish.r*(.24+.76*varnish.g);
		dye*=1.+crisp*(.161*(varnish.b-.5)-.19*varnish.g);
		dye=mix(dye,art_color(vec3(.468,.291,.173)),.49*chips*crisp);
		rough+=crisp*(.179*chips+.121*varnish.g);
#endif
	}else if(part==4.){
		dye=texture(brick,plane*.737+lot).rgb;
		dye*=vec3(1.05,.924,.828)*(.701+.42*smoothstep(.132,.238,local.y));
	}else{
		vec3 limestone=texture(stone,plane*.71+lot).rgb;
		dye*=.761+.542*limestone.r-.102*limestone.g;
		rough=.66+.21*limestone.b;
	}
	ALBEDO=dye*(.477+.523*UV.y)*(1.-rain*.158);
	ROUGHNESS=clamp(rough-rain*(part==5.?.022:.165),.102,.944);
	EMISSION=glow*(.685+.315*UV.y);
	METALLIC=metal;
	AO=UV.y;
}
