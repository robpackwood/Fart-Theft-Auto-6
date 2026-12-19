shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/interior.gdshaderinc"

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
varying flat float finish_id;

void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local=VERTEX;
	direction=NORMAL;
	face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	house=INSTANCE_CUSTOM;
	if(house.r<.02){house=vec4(.461,.642,.676,1.);}
	finish_id=round(UV.x);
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
	int id=int(finish_id);
	vec3 grit=texture(stucco,map*.38).rgb;
	vec2 bump=texture(plaster,map*.38).rg*2.-1.;
	vec3 surface=mix(vec3(.48),grit,.79);
	if(id==12||id==13||id==25){
		tint=art_color(house.rgb)*(.75+grit*.49);
		if(id==13){
			float row=local.y*6.42;
			float lip=slot(row,.045,aa*4.);
			float detail=1.-smoothstep(.057,.18,aa);
			tint*=mix(1.,.913+.168*fract(row)-.41*lip,detail);
			raised=(.52*lip-.065)*detail;
		}
		if(id==25)gloss=.65;
		float base=1.-smoothstep(.0,.81,local.y);
		float shade=1.-smoothstep(.03,.45,3.21-local.y);
		tint*=1.-.35*base-.24*shade*(1.-step(3.19,local.y));
	}else if(id==15||id==16){
		// Stagger the shingle joints and round the pantile channels.
		vec2 r=abs(direction.x)>abs(direction.z) ? local.zx : local.xz;
		r*=id==15 ? vec2(3.73,5.17) : vec2(4.12,2.79);
		float row=floor(r.y);
		if(id==15)r.x+=.5*mod(row,2.);
		float rand=room_lottery(floor(r));
		float cap=cos(r.x*6.283);
		float lap=slot(r.y,.04,aa*3.);
		float seam=slot(r.x,.024,aa*3.);
		tint*=mix(1.,(.88+.26*rand)*(1.-.32*lap-.23*seam+(id==16?.16*cap:.113*fract(r.y))),near);
		tint*=.72+grit*.54;
		raised=near*(.61*lap+(id==16?-.387*sin(6.283*r.x):.0));
		gloss=.74-.43*rain;
	}else if(id==17){
		tint=texture(masonry,map*.416).rgb*1.08;
	}else if(id==18){
		vec3 right=cross(vec3(.0,1.,.0),normal);
		vec2 slope=vec2(dot(view,right),view.y)/max(.08,-dot(view,normal));
		float tenant=room_lottery(floor(point.xz*.04)+floor(local.y/3.)+house.a*59.);
		float lit=night*step(.195,tenant);
		vec3 lamp=mix(vec3(1.,.663,.32),vec3(.64,.822,1.),step(.794,tenant));
		vec3 room=art_color(vec3(.38,.33,.31))*lamp;
		if(distance_m<118.){
			float cover=.0;
			float level=fract(house.a*43.);
			float spread=clamp(aa*.39,.001,.14);
			room=suite_interior(UV2,slope*1.42,tenant,level,lamp,false,lit,spread);
			room=window_shades(room,UV2+slope*.055,tenant,level,spread,false,lamp,lit,cover);
			room=art_color(room);
		}
		vec3 refl=reflect(view,normal);
		vec3 sky=art_color(mix(gas_horizon,gas_sky,clamp(refl.y,0.,1.)));
		if(gas_rt&&distance_m<109.)sky=trace_city(point+normal*.146,refl,.132);
		float fresnel=pow(1.-max(.0,-dot(normal,view)),3.);
		tint=vec3(.032,.049,.081);
		glow=mix(room*(.66+.99*lit-.47*night*(1.-lit)),sky,clamp(.421+.497*fresnel-.211*lit,.0,1.));
		gloss=.14;
	}else if(id==19){
		vec2 pos=point.xz;
		float blades=.5+.5*sin(pos.x*3.76);
		tint=texture(turf,pos*.367).rgb*vec3(.96,1.21,.92)*(.88+.12*blades);
		tint*=.59+.41*smoothstep(.0,.95,max(abs(local.x)-5.3,abs(local.z)-4.));
	}else if(id==20){
		tint*=.67+1.16*texture(bark,map*vec2(.77,.27)).rgb;
	}else if(id==21){
		tint*=.39+1.43*texture(turf,(map+point.xy*.42)*1.25).rgb;
		tint*=.49+.62*smoothstep(.0,.53,local.y);
	}else if(id==22){
		tint*=.52+.76*grit;
		float joint=max(slot(local.x*1.6,.011,aa),slot(local.z*1.6,.011,aa));
		tint*=1.-.51*near*joint;
		gloss=.721-.57*rain;
	}else if(id==24){
		glow=tint*(.14+2.91*night);
	}else{
		tint*=.81+.29*surface;
		gloss=id==2?.32:.61;
	}
	if(id!=18){
		if(local.z>3.924){
			float bulb=length(vec3(abs(local.x)-1.244,(local.y-2.181)*.61,local.z-4.161));
			glow+=tint*vec3(1.,.68,.35)*night*(.071+1.04*exp(-2.45*bulb));
		}
		if(wet)tint*=.79;
		vec3 tangent=normalize(cross(abs(normal.y)>.96 ? vec3(0.,0.,1.) : vec3(0.,1.,0.),normal));
		vec3 binormal=cross(normal,tangent);
		vec3 changed=normalize(normal+near*(tangent*bump.x*.22+binormal*(bump.y*.22+raised)));
		NORMAL=normalize(mat3(VIEW_MATRIX)*changed);
	}
	ALBEDO=tint;
	ROUGHNESS=gloss;
	EMISSION=glow;
	SPECULAR=.45;
}
