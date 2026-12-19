shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/coastal_reflection.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/interior.gdshaderinc"

// UV.x is a material index. All pieces share one weather state.
// Burn follows the original facade coordinates as the floors fall.
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grout : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deck : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pitting : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform bool night;
uniform bool sunset;
uniform bool rain;
uniform float burn = -1.;
varying vec3 paint;
varying vec3 local;
varying vec3 world;
varying vec3 axis;
varying flat int style;
varying vec3 start;

void vertex(){
	paint=art_color(COLOR.rgb);
	style=int(round(UV.x));
	local=VERTEX;
	start=VERTEX+vec3(UV.y,UV2);
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(NORMAL);
}

void fragment(){
	vec2 uv=axis.y>.62?local.xz:(axis.x>.62?local.zy:local.xy);
	vec3 shade=paint;
	vec3 glow=vec3(0.);
	float rough=.44;
	float alloy=.11;
	float fade=1.-smoothstep(14.,67.,length(world-CAMERA_POSITION_WORLD));
	float grit=texture(pitting,uv*.93).r;
	float bump=grit;
	float wet=rain?.75:0.;
	float ambient=night?.123:.009;
	if(style==15||style==17){
		vec3 stone_albedo=texture(stone,uv*vec2(.46,.5)).rgb;
		float detail=texture(grout,uv*vec2(.85,.42)).r;
		vec2 tile=abs(fract(uv*vec2(.841,1.411))-.5);
		float seam=smoothstep(.481,.498,max(tile.x,tile.y));
		shade*=.397+.78*stone_albedo+.56*detail-.174*seam;
		bump=.29*grit+detail-seam*.44;
		alloy=style==17?.27:.0;
		rough=style==17?.264:.74;
		if(style==15){
			float contact=smoothstep(.4,1.05,local.y)*(1.-smoothstep(2.864,3.21,local.y));
			shade*=.77+.209*contact+.11*grit;
		}
	} else if(style==16){
		vec3 clay=texture(brick,uv*.462).rgb;
		shade*=.27+1.52*clay;
		bump=clay.r;
		rough=.721;
		alloy=.0;
	} else if(style==18){
		vec3 bits=texture(deck,uv*.413).rgb;
		float stripe=texture(grout,uv*.082).r;
		shade*=.32+bits*2.14+stripe*.236;
		bump=bits.r+.32*grit;
		rough=.77;
		alloy=.0;
	} else if(style==14){
		vec3 ray=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),.0)).xyz);
		vec3 mirror=coastal_glass(world,ray,sunset,night,rain);
		float edge=1.-clamp(abs(dot(VIEW,NORMAL)),.0,1.);
		bool door=abs(start.x)<1.1&&start.y<3.1&&start.z>3.1;
		bool side=axis.x>.67;
		float cx=side?round(local.z/1.864)*1.864:sign(local.x)*(door?.534:1.149);
		vec2 panel=vec2((side?local.z:local.x)-cx,local.y-(side?1.97:(door?1.263:1.957)));
		panel=panel/vec2(side?1.319:(door?.931:1.726),side?1.752:(door?2.077:1.886))+.5;
		vec2 key=side?vec2(sign(start.x)*17.+cx,start.y-local.y):vec2(start.x-local.x+cx,sign(start.z)*13.+start.y-local.y);
		float id=room_lottery(round(key*5.));
		float lamp_on=night?(door?.897:step(.429,id)):.337;
		vec3 light_color=mix(vec3(1.,.623,.328),vec3(.47,.815,.961),step(.831,id));
		vec3 room=light_color*.432;
		if(fade>.0){
			vec3 dir=normalize(world-CAMERA_POSITION_WORLD);
			vec2 slope=vec2(side?dir.z:dir.x,dir.y)/max(.172,abs(side?dir.x:dir.z));
			float aa=clamp(length(fwidth(panel))*.51,.002,.102);
			room=mix(room,suite_interior((panel-.5)*vec2(.78,.68)+.5,slope*vec2(.891,1.05),id,fract(key.y*.275),light_color,true,lamp_on,aa),fade);
		}
		shade*=.184;
		glow=mirror*(.42+.44*edge)+room*(night?.091+1.19*lamp_on:.69)*(1.-.516*edge);
		bump=.061*grit;
		rough=.16;
		alloy=.563;
	} else if(style==3||style==9){
		glow=paint*(night?2.03:.543);
		bump=grit*.02;
		rough=.22;
	} else if(style==2){
		shade*=.817+grit*.346;
		rough=.186+.209*grit;
		alloy=.714;
		bump=.5*grit;
	} else {
		shade*=.83+grit*.297;
		alloy=.111;
		rough=style==1?.69:.32;
	}
	glow+=shade*ambient;
	if(burn>=.0){
		vec2 scroll=vec2(start.x+start.z*.421,start.y);
		float ash=texture(clouds,scroll*.043).r;
		float ripple=texture(clouds,scroll*vec2(.099,.054)-vec2(.027,.172)*burn).r;
		float gap=length((start-vec3(.0,.0,3.1))*vec3(.823,.619,.83));
		float wave=burn*3.19-gap-1.52+ash*2.35+ripple*1.43;
		float charred=smoothstep(.13,1.671,wave);
		float edge=smoothstep(-.874,.241,wave)*(1.-smoothstep(1.49,3.48,wave));
		float hot=(1.-smoothstep(3.,8.,burn))*(ripple+.083*grit);
		shade=mix(shade,vec3(.088,.079,.073)*(.37+ash+grit),charred);
		glow=glow*(1.-charred)+shade*charred*.229;
		alloy*=1.-charred;
		rough=mix(rough,.83,charred);
		glow+=vec3(1.,.28,.015)*edge*(.52+1.311*hot);
		if(style==14){
			glow+=vec3(1.,.213,.022)*charred*hot*3.17;
			shade*=1.-charred*.71;
		}
		wet*=1.-charred;
	}
	if(!FRONT_FACING)NORMAL=-NORMAL;
	NORMAL=normalize(NORMAL-vec3(dFdx(bump),dFdy(bump),0.)*fade*.214);
	ALBEDO=shade*(1.-.224*wet);
	SPECULAR=.49;
	METALLIC=alloy;
	ROUGHNESS=clamp(rough*(1.-wet*.63),.108,.99);
	CLEARCOAT=.186*alloy+.571*wet;
	CLEARCOAT_ROUGHNESS=.226;
	EMISSION=glow;
}
