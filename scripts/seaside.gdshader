shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/stone_finish.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"
#include "res://scripts/glass_finish.gdshaderinc"
#include "res://scripts/coastal_reflection.gdshaderinc"
#include "res://scripts/interior.gdshaderinc"

#include "res://scripts/street_display.gdshaderinc"
OBJECT_VALUE float trade_display=0.;
uniform bool night;
uniform bool rain;
uniform bool sunset;
uniform sampler2D limestone : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;
varying vec3 outward;
varying flat vec2 address;
varying flat vec2 size_m;
varying flat float metal;
varying flat float finish;

void vertex() {
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	outward=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	size_m=UV2;
	address=floor(MODEL_MATRIX[3].xz/23.);
	finish=COLOR.a;
	metal=step(max(COLOR.r,max(COLOR.g,COLOR.b)),.562);
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment() {
	float damp=rain?1.:0.;
	float dist=distance(CAMERA_POSITION_WORLD,world);
	vec3 normal=normalize(outward);
	vec3 geom=mat3(VIEW_MATRIX)*normal;
	vec3 sight=mat3(INV_VIEW_MATRIX)*VIEW;
	float rim=pow(1.-clamp(abs(dot(sight,normal)),0.,1.),3.);
	float salt=room_lottery(address);
	float supply=city_supply(world);
	float exposure=.52+.48*smoothstep(-.82,.28,normal.y);
	vec2 at=abs(normal.y)>.55?world.xz:vec2(abs(normal.x)>.65?world.z:world.x,-world.y);
	vec2 dx=dFdx(at),dy=dFdy(at);
	float pixel=max(length(dx),length(dy));
	float detail=1.-smoothstep(.008,.043,pixel);
	float relief=.0;
	float rough=.681;
	vec3 paint=COLOR.rgb;
	NORMAL=geom;

	if(finish<.1){
		// Phosphor strips are brightest under their overhangs at night.
		ALBEDO=paint*(night?.412:.71)*exposure;
		EMISSION=paint*supply*(night?1.09:(sunset?.51:.137));
		ROUGHNESS=.34;
	}else if(finish<.56){
		// Keep the room flat behind the arcing glass. Rotate the view back to
		// the centre of the bay, then intersect the chord at the two jambs.
		bool curved=size_m.x<0.;
		float turn=curved?(UV.x-.5)*1.5707963:0.;
		float c=cos(turn),s=sin(turn);
		vec3 axis=vec3(c*normal.x-s*normal.z,0.,s*normal.x+c*normal.z);
		vec3 along=vec3(axis.z,0.,-axis.x);
		float width=abs(size_m.x);
		float radius=.636619772*width;
		float offset=curved?s*radius:(UV.x-.5)*width;
		float setback=curved?radius*(c-.70710678):0.;
		vec2 center=world.xz-(offset*along.xz+axis.xz*setback);
		float level=round((world.y-size_m.y*(UV.y-.5))*2.);
		float tenant=room_lottery(floor(center+.5)+vec2(3.78,11.2)*level);
		float wet=damp*(.59+.41*UV.y);
		vec2 pane=vec2(UV.x*(curved?3.:5.),UV.y);
		vec2 local=vec2(fract(pane.x),UV.y);
		vec2 margin=min(local,1.-local)*vec2(width/(curved?3.:5.),size_m.y);
		vec2 site=vec2(UV.x*width,world.y);
		vec3 film=glass_condition(site+tenant,margin,wet,dist);
		vec3 horizontal=vec3(normal.z,0.,-normal.x);
		vec3 glass_n=normalize(normal+horizontal*(film.x+.009*(local.x-.5))+vec3(.0,film.x*.43,.0));
		vec3 ray=reflect(-sight,glass_n);
		vec3 reflection;
		if(gas_rt && dist<62.)reflection=trace_city(world+ray*.112,ray,.081);
		else reflection=art_color(coastal_glass(world,ray,sunset,night,rain));
		reflection*=vec3(.941,.991,1.042);
		vec3 lamp=mix(vec3(1.,.694,.422),vec3(.773,.836,.94),step(.773,tenant));
		float power=night?(level<3.?.874:step(.36,tenant)):.292;
		float ceiling=1.-.38*smoothstep(.714,.998,UV.y);
		vec3 room=lamp*(.469+.212*UV.y);
		float quality=1.-smoothstep(21.,47.,dist);
		bool display=level<3.;
		if(display && quality>.0){
			vec2 shift=vec2(dot(sight,along),sight.y)/max(dot(sight,axis),.45);
			shift=clamp(shift,vec2(-1.),vec2(1.));
			vec2 start=vec2(.5,.433)+(vec2(offset,(UV.y-.5)*size_m.y)-shift*setback)*vec2(.25,.333333);
			vec3 goods=street_display(trade_display,tenant,start,shift,.526*pixel,TIME);
			room=mix(room,goods,quality);
			bool late=trade_display==11.||trade_display==12.||trade_display==15.;
			power=late?.815:.511;
		}else if(quality>.0){
			vec2 plane=curved?vec2(2.41,1.8075):vec2(max(2.4,width*1.094),1.811);
			vec2 slope=-vec2(dot(sight,along),sight.y)/max(dot(sight,axis),.107);
			vec2 pos=vec2(offset,(UV.y-.5)*size_m.y);
			vec2 start=.5+(pos+slope*setback)/plane;
			float screen=clamp(max(length(dx),length(dy))*.561,.001,.102);
			vec3 furnished=suite_interior(clamp(start,vec2(.001),vec2(.999)),slope*1.833/plane,tenant,salt,lamp,!curved,power,screen);
			float visible=smoothstep(.004,.369,dot(axis,sight));
			room=mix(room,furnished,quality*visible);
		}
		room*=ceiling*(night?.139+1.041*power:.874);
		float reflectance=min(.944,(display?(night?.202:.362):(night?.283:.517))+.606*rim);
		vec3 total=mix(art_color(room),reflection,reflectance);
		total=pane_finish(total,film,reflection);
		float gasket=1.-smoothstep(.007,.013,min(margin.x,margin.y));
		total*=1.-.76*gasket;
		NORMAL=mat3(VIEW_MATRIX)*glass_n;
		ALBEDO=total*.34;
		EMISSION=total*(night?1.124:.81)*mix(.089,1.,supply);
		ROUGHNESS=.179+.163*film.y+.39*gasket;
		METALLIC=.158*(1.-gasket);
	}else if(finish<.70 || metal>.5){
		bool copper=finish<.70;
		rough=copper?.32:.437;
		float alloy=copper?.709:.372;
		if(copper)paint*=vec3(.703,.629,.491);
		if(detail>.0)paint=metal_finish(paint,at,.383+.338*salt,alloy,detail,rough);
		ALBEDO=paint*exposure*(1.-.142*damp);
		METALLIC=alloy;
		ROUGHNESS=clamp(rough-.138*damp,.151,.846);
		SPECULAR=.462;
	}else{
		vec3 grains=textureGrad(limestone,at*.87,dx*.87,dy*.87).rgb;
		paint*=mix(vec3(.856,.879,.891),vec3(1.,.954,.901),salt);
		paint*=.754+.259*grains.r-.15*grains.g;
		relief=.00107*(grains.r-.633*grains.g);
		paint=stone_finish(paint,at,dx,dy,address,.33+.37*salt,.913,.72,damp,.884,relief,rough);
		ALBEDO=paint*exposure*(1.-.162*damp);
		ROUGHNESS=clamp(rough-.218*damp,.242,.911);
		SPECULAR=.312;
	}
	vec3 x=dFdx(VERTEX),y=dFdy(VERTEX);
	vec3 a=cross(y,geom),b=cross(geom,x);
	float det=dot(a,x);
	vec3 d=sign(det)*(a*dFdx(relief)+b*dFdy(relief))/max(.0000001,abs(det));
	NORMAL=normalize(NORMAL-detail*d);
}
