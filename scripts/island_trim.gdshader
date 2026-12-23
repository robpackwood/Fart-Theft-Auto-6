shader_type spatial;
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"

#include "res://scripts/room_hit.gdshaderinc"
#include "res://scripts/window_sets.gdshaderinc"
#include "res://scripts/glass_finish.gdshaderinc"
#include "res://scripts/window_goods.gdshaderinc"
#include "res://scripts/skyline_edges.gdshaderinc"

uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D occupancy:hint_default_black,repeat_disable,filter_nearest;
uniform sampler2DArray drapery:source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform bool stores=false;
varying flat float tenancy;
uniform bool wet=false;
varying flat float pad;
varying vec3 point;
varying vec3 face;
varying flat vec4 paint;
varying flat vec2 span;
varying flat vec2 center;
varying flat vec2 vertical;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	paint=INSTANCE_CUSTOM;
	pad=round(COLOR.a*128.);
	span=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	center=MODEL_MATRIX[3].xz;
	tenancy=0.;
	if(stores){
		vec2 grid=(floor(center/23.)+vec2(48.5))/96.;
		tenancy=round(255.*textureLod(occupancy,grid,0.).r);
	}
	vertical=vec2(MODEL_MATRIX[3].y,length(MODEL_MATRIX[1].xyz));
}

// One retail volume spans all the display panes. The side returns and
// ceiling are real ray intersections so stock never repeats into the sky.
vec3 retail_space(vec2 p, vec2 slope, float width, float shop, float aa, vec3 tint) {
	vec2 start = vec2(p.x/width+0.5,p.y/2.82);
	vec4 hit = room_hit(start,slope*2.88/vec2(width,2.82));
	vec2 back = vec2((hit.x-0.5)*width,hit.y*2.82);
	vec2 front = p+slope*1.48;
	float door = 1.0-smoothstep(0.57,0.67,abs(back.x));
	float mood = fract(shop*19.437);
	vec3 wood = mix(vec3(0.25,0.16,0.12),vec3(0.53,0.39,0.25),mood);
	vec3 room = tint*0.49;
	float edge = min(1.0-hit.z,min(hit.x,1.0-hit.x));
	if (hit.w==2.0) {
		vec2 grid = abs(fract(vec2(back.x*0.94,hit.z*2.0))-0.5);
		float lamp = 1.0-smoothstep(0.04,0.09+aa,length(grid));
		room = vec3(0.31,0.27,0.25)*(0.41+0.59*smoothstep(0.0,0.055,edge));
		room += tint*(1.34*lamp+0.36*exp(-6.0*length(grid)));
	} else if (hit.w==3.0) {
		vec2 joint = 0.5-abs(fract(vec2(back.x*2.0,hit.z*6.0))-0.5);
		room = vec3(0.32,0.28,0.26)*(0.74+0.26*smoothstep(0.0,0.046,min(joint.x,joint.y)));
	} else if (hit.w==1.0) {
		vec2 panel = abs(fract(hit.zy*vec2(1.0,4.0))-0.5);
		room = wood*(0.41+0.28*smoothstep(0.0,0.063,min(hit.z,1.0-hit.z)));
		room += tint*interior_rect(panel,vec2(0.39,0.029),aa)*0.28;
	} else if (shop<0.43) {
		// A cafe, with illuminated menu panels above a timber counter.
		vec2 panel = vec2(fract(back.x*0.91)-0.5,back.y-1.99);
		float board = interior_rect(panel,vec2(0.447,0.364),aa);
		float rule = interior_rect(panel-vec2(0.0,0.229),vec2(0.28,0.037),aa);
		vec2 menu = vec2(panel.x,fract(panel.y*14.0)-0.5);
		float entry = room_lottery(floor(vec2(back.x*0.91,back.y*14.0)));
		float text_row = interior_rect(menu+vec2(0.13,0.0),vec2(0.127+entry*0.082,0.096),aa*3.2);
		float prices = interior_rect(menu-vec2(0.297,0.0),vec2(0.057,0.092),aa*3.2);
		float ink = max(text_row,prices)*step(panel.y,0.146)*step(-0.29,panel.y);
		room = mix(wood*(0.77+0.11*sin(back.x*48.0)),vec3(0.105,0.158,0.15),board);
		float brass=interior_rect(panel,vec2(.463,.377),aa)-board;
		float letters=smoothstep(.12,.24,fract(menu.x*46.+entry*7.5));
		room += tint*(board*(rule+ink*(.27+.49*letters))+.55*brass);
		float spot=1.-smoothstep(.0,.92,length(vec2(panel.x,back.y-1.75)));
		room*=.56+.64*spot;
		vec2 bar = p+slope*2.2;
		float counter = 1.0-smoothstep(0.98,1.01,bar.y);
		float rim = interior_rect(bar-vec2(0.0,1.0),vec2(width,0.033),aa);
		room = mix(room,wood*(0.81-.28*smoothstep(.405,.498,abs(fract(bar.x*5.)-.5))),counter);
		room += rim*vec3(0.61,0.47,0.31);
		float register=interior_rect(bar-vec2(1.14,1.131),vec2(.187,.115),aa);
		float screen=interior_rect(bar-vec2(1.14,1.152),vec2(.155,.073),aa);
		room=mix(room,vec3(.108,.087,.094),register);
		room+=screen*vec3(.35,.49,.48)*(.41+step(.5,fract(bar.y*43.))*.4);
		vec2 urn=vec2(abs(bar.x+1.57),bar.y-1.268);
		float steel=interior_rect(urn,vec2(.232,.231),aa);
		room=mix(room,vec3(.41,.442,.438)*(.71+.6*exp(-138.*urn.x*urn.x)),steel);
		room+=vec3(.94,.49,.19)*interior_rect(urn-vec2(.11,.064),vec2(.041,.016),aa);
	} else {
		// Alternating book spines or glass bottles, with an entrance
		// interrupting the rear display and a shadow under each shelf.
		bool books = shop>0.73;
		vec2 stock = back*(books?vec2(9.28,2.9):vec2(4.76,2.33));
		float item = room_lottery(floor(stock)+vec2(shop*17.3,3.0));
		vec2 cell = fract(stock);
		float level = cell.y/(item*(books?0.27:0.54)+(books?0.59:0.32));
		float radius = books?0.44:mix(0.337,0.121,smoothstep(0.63,0.81,level)*step(0.42,item));
		float live = step(0.084,item)*(1.0-step(2.45,back.y));
		float pack = (1.0-smoothstep(radius-0.051,radius+aa,abs(cell.x-0.5)))*step(level,1.0)*live;
		vec3 goods = mix(vec3(0.73,0.26,0.09),vec3(0.11,0.58,0.47),fract(item*3.27));
		float band = step(abs(level-0.39),books?0.031:0.12);
		goods = mix(goods,vec3(0.98,0.84,0.63),0.76*band);
		goods *= 1.0-smoothstep(0.04,0.36,abs(cell.x-0.43))*0.48;
		goods += vec3(0.61)*step(abs(cell.x-0.31),0.023)*step(level,0.69);
		room = mix(wood*0.53,goods,pack)*(1.0-0.54*smoothstep(0.63,0.91,cell.y));
		room = mix(room,wood*1.24,step(0.912,cell.y));
		room = mix(room,vec3(0.09,0.116,0.127),door*step(back.y,2.26));
	}
	float near_plane = smoothstep(0.512,0.524,hit.z)*smoothstep(.54,.62,abs(front.x));
	// Furniture just behind the plate glass hides different portions of
	// the rear display as the viewing direction moves across the street.
	if (shop<0.43) {
		vec2 table = vec2((fract(front.x/1.81)-0.5)*1.81,front.y);
		float top = interior_rect(table-vec2(0.0,0.84),vec2(0.476,0.029),aa);
		float stem = interior_rect(table-vec2(0.0,0.43),vec2(0.034,0.405),aa);
		float seat = interior_rect(vec2(abs(table.x)-0.667,table.y-0.73),vec2(0.073,0.265),aa);
		seat=max(seat,interior_rect(vec2(abs(table.x)-.548,table.y-.49),vec2(.19,.057),aa));
		float leg=interior_rect(vec2(abs(abs(table.x)-.549)-.136,table.y-.229),vec2(.019,.227),aa);
		room=mix(room,wood*.58,leg*near_plane);
		room = mix(room,vec3(0.49,0.165,0.081)*(.57+.55*smoothstep(.51,.88,table.y)),seat*near_plane);
		room = mix(room,wood*vec3(1.37,1.19,1.0),top*near_plane);
		room *= 1.0-0.79*stem*near_plane;
		float cup = interior_rect(table-vec2(0.22,0.93),vec2(0.057,0.063),aa);
		room = mix(room,vec3(0.82,0.78,0.62),cup*near_plane);
	} else {
		float poster = room_lottery(vec2(floor(front.x*0.46),shop*10.4));
		vec2 stand = vec2((fract(front.x*0.46)-0.5)*2.174,front.y);
		stand.y += poster*0.13;
		near_plane *= step(0.27,poster);
		float plinth = interior_rect(stand-vec2(0.0,0.315),vec2(0.69,0.394),aa);
		float cover = interior_rect(stand-vec2(0.0,1.029),vec2(0.28,0.319),aa);
		float label = interior_rect(stand-vec2(0.0,0.813),vec2(0.168,0.021),aa);
		float disk = 1.0-smoothstep(0.12,0.132+aa,length(stand-vec2(0.46*(poster-0.63),1.17)));
		float mountain = 1.0-smoothstep(0.99,1.0+aa,stand.y+abs(stand.x+0.091)*0.52);
		mountain *= smoothstep(0.86,0.87+aa,stand.y);
		float stripe = interior_rect(stand-vec2(0.0,0.759),vec2(0.105,0.01),aa);
		vec3 print_color = mix(vec3(0.098,0.31,0.328),vec3(0.77,0.28,0.098),fract(poster*3.28));
		print_color *= 1.0-mountain*0.54;
		room = mix(room,wood*0.86,plinth*near_plane);
		room = mix(room,mix(print_color,vec3(0.92,0.76,0.46),max(stripe,max(label,disk))),cover*near_plane);
	}
	return room;
}

float distance_box(vec2 p,vec2 half_size) {
	vec2 d=abs(p)-half_size;
	return min(max(d.x,d.y),0.)+length(max(d,vec2(.0)));
}

// Cast a contact shadow onto the correct slab even with directional
// shadows disabled. The same footprint holds dirt after rain.
vec2 roof_shadow(vec2 delta,vec2 width,float stamp) {
	float unit=mod(stamp,32.)/16.;
	float kind=floor(stamp/32.);
	vec2 p=delta/max(.02,unit);
	if(kind==0.){
		float screen=distance_box(p-vec2(.704,-.672),vec2(1.514,1.723));
		float flue=distance_box(p-vec2(-1.52,1.12),vec2(.711,.947));
		return vec2(min(screen,flue)*unit,.0);
	}
	if(kind==1.){
		float azimuth=atan(p.x,p.y);
		float step_a=(floor(azimuth/(PI/3.))+.5)*PI/3.;
		float contact=distance_box(p-vec2(sin(step_a),cos(step_a))*1.22,vec2(.21));
		return vec2(contact,.34*(1.-smoothstep(.37,2.19,length(p))));
	}
	if(kind==2.)return vec2(length(p)-2.76,.0);
	return vec2(distance_box(p,vec2(2.71)),.0);
}

void fragment(){
	vec2 uv=abs(face.y)>0.6?point.xz:vec2(abs(face.x)>0.5?point.z:point.x,point.y);
	float grains=aggregate_relief(stone,uv*0.55);
	vec3 c=art_color(paint.rgb)*(1.0+grains*1.46);
	float night=1.0-gas_sun.w;
	ROUGHNESS=clamp(0.74+grains,0.4,0.97);
	EMISSION=vec3(0.);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	float profile_height=.0;
	vec2 plaster_dx=dFdx(uv),plaster_dy=dFdy(uv);
#endif
	if (!stores && paint.a<.6) {
		if (paint.a<.18) {
			// A red aircraft beacon on the antenna, with independent phases.
			float pulse=fract(TIME*(1944./3600.)+room_lottery(floor(center)));
			float flash=1.-smoothstep(.065,.218,pulse);
			EMISSION=art_color(paint.rgb)*(.18+night*(.08+flash*2.46));
		} else {
			float section=abs(point.y-vertical.x)/max(.02,vertical.y);
			float led=1.-smoothstep(.23,.42,section);
			float mask=(1.-abs(face.y))*(.34+.66*led);
			EMISSION=art_color(paint.rgb)*(.12+night*1.61)*mask;
		}
	}
	if(!stores && face.y>.5 && min(span.x,span.y)>2. && vertical.x>6.6){
		// Rooftop membrane, parapet flashing, access tiles and service
		// lighting. Keep the bright crown restricted to its perimeter.
		vec2 delta=span*.5-abs(point.xz-center);
		float edge_m=min(delta.x,delta.y);
		float aa=clamp(length(fwidth(point.xz)),.012,.73);
		float outer=1.-smoothstep(.11-aa*.44,.19+aa*.44,edge_m);
		vec2 tiles=.5-abs(fract((point.xz-center)*.77)-.5);
		float seam=(1.-smoothstep(.008,.023+aa*.4,min(tiles.x,tiles.y)))*(.041/max(.041,aa));
		float pigment=room_lottery(floor((point.xz-center)*.77));
		vec3 bitumen=art_color(mix(vec3(.29,.32,.37),paint.rgb,.28))*(.84+.19*pigment+grains*.8);
		c=mix(bitumen*(1.-seam*.62),c,outer);
		float nearby=1.-smoothstep(.073,.31,aa);
		if(nearby>.0){
			vec2 pos=point.xz-center;
			float drainage=mineral_field(point.xz*.72+center);
			float debris=mineral_field(point.xz*2.84);
			float damp=smoothstep(.28,.67,.64*drainage+.36*debris+grains*.55);
			float runoff=1.-smoothstep(.09,.83,edge_m);
			float rim=1.-smoothstep(.015,.132+aa,abs(edge_m-.29));
			float curb=1.-smoothstep(.012,.055+aa,abs(edge_m-.146));
			float ash=(.54+.46*debris)*damp;
			float low=0.;
			if(pad<127.){
				vec2 field=roof_shadow(pos,span,pad);
				float dist=max(.0,field.x);
				low=1.-smoothstep(.02,.37,dist);
				low=.62*low+field.y+.22*(1.-smoothstep(.02,1.11,dist));
				ash+=.34*low;
			}
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
			// The tile path crosses the service side of the deck. Keep
			// the real contact shadows from the equipment on top.
			bool along_x=fract(dot(center,vec2(.324,.843)))>.5;
			float walk=along_x?abs(pos.y+.5*span.y-1.146):abs(pos.x+.5*span.x-1.146);
			float path=1.-smoothstep(.398,.431+aa,walk);
			float mix_felt=nearby*(1.-outer)*(1.-path)*(1.-smoothstep(.061,.171,aa));
			float depth_m=.0;
			float surface_rough=.82;
			float pond=.0;
			vec3 sheet=mineral_roof(mix(vec3(.105,.099,.095),bitumen,.31),pos+fract(center*.331)*4.32,
				plaster_dx,plaster_dy,runoff,wet?1.:.0,depth_m,surface_rough,pond);
			c=mix(c,sheet,mix_felt);
			profile_height=mix_felt*depth_m+.016*path*nearby;
#endif
			float fold=min(1.,.63*ash+.31*rim+.27*runoff);
			c*=1.+nearby*(.29*debris+.12*curb-.62*fold-.66*low);
			c=mix(c,art_color(vec3(.37,.347,.24)),.15*ash*nearby);
			float dampness=(wet?1.:.0)*smoothstep(.27,.53,damp+grains*.72)*nearby;
			ROUGHNESS=mix(.73+grains*.35,.24,dampness);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
			ROUGHNESS=mix(ROUGHNESS,surface_rough,mix_felt);
			dampness=mix(dampness,pond,mix_felt);
#endif
			if(wet) {
				vec3 ray=reflect(normalize(point-CAMERA_POSITION_WORLD),face);
				vec3 reflection=art_color(mix(gas_horizon,gas_sky,clamp(ray.y,.0,1.)));
				EMISSION+=reflection*dampness*(.29-.12*ray.y)*(1.-low);
			}
		}
		float ring=1.-smoothstep(.0,.49,edge_m);
		vec3 led_color=art_color(paint.rgb);
		EMISSION+=led_color*night*ring*(paint.a<.6?.18:.028);
	}
	if (!stores && abs(face.y)<.5 && vertical.y>4. && min(span.x,span.y)<.84){
		// Long precast corner columns, with tie holes and a rebated seam
		// between each module. The ends catch light from the windows.
		float x=uv.x-(abs(face.x)>.5?center.y:center.x);
		float y=mod(point.y-vertical.x+.5*vertical.y+.263,3.08);
		float aa=max(.0001,length(fwidth(uv)));
		float fade=1.-smoothstep(.046,.16,aa);
		float joint=1.-smoothstep(.006,.016+aa,min(y,3.08-y));
		float edge=abs(abs(x)-.247);
		float groove=1.-smoothstep(.006,.017+aa,edge);
		float hole=1.-smoothstep(.014,.023+aa,length(vec2(abs(x)-.149,y-.094)));
		float water=mineral_field(uv*vec2(6.,.63));
		c*=1.+fade*(.11-.23*water-.47*joint-.59*hole-.31*groove);
		float glow=1.-smoothstep(.0,.36,abs(abs(x)-.32));
		EMISSION+=c*art_color(vec3(1.,.697,.324))*night*.42*glow;
	}
	if (!stores && abs(face.y)<.5 && vertical.y<.5 && vertical.x>5. && min(span.x,span.y)>3. && paint.a>.6) {
		float seed=room_lottery(floor(center));
		float trim=1.-smoothstep(.019,.071,abs(point.y-vertical.x+.046));
		vec3 lamp=art_color(mix(vec3(1.,.48,.2),vec3(.36,.81,1.),step(.47,seed)));
		EMISSION+=lamp*trim*night*.66*step(.58,fract(seed*15.));
	}
	if (!stores && vertical.x>4.0 && vertical.y>0.7 && min(span.x,span.y)>0.85 && abs(face.y)<0.5) {
		// Recessed aluminium screening around rooftop equipment.
		bool side=abs(face.x)>0.5;
		float extent=side?span.y:span.x;
		float y=point.y-vertical.x;
		float x=uv.x-(side?center.y:center.x);
		float pitch=extent/max(1.0,round(extent/1.47));
		vec2 footprint=clamp(fwidth(uv),vec2(0.002),vec2(0.59));
		float rail=(0.5-abs(fract((x+0.5*extent)/pitch)-0.5))*pitch;
		float sidewall=smoothstep(0.05-footprint.x,0.11+footprint.x,rail);
		float vent=sidewall*(1.0-smoothstep(-footprint.y,0.08+footprint.y,abs(y)-0.5*vertical.y+0.22));
		float slat=smoothstep(0.09,0.84,fract(point.y*7.1));
		float band=(slat-0.5)*(1.0-smoothstep(0.012,0.081,footprint.y));
		c*=1.0-vent*(0.59+band*0.38);
		ROUGHNESS=0.57+band*0.29;
		METALLIC=0.27;
		if(vertical.x>12. && vertical.y>1.1){
			float regular=room_lottery(floor(center));
			float cone=clamp((y+vertical.y*.5)/vertical.y,.0,1.);
			float width=.09+cone*.36;
			float wash=1.-smoothstep(.01,width,abs(fract(x/3.+.5)-.5));
			vec3 tint=art_color(mix(vec3(1.,.49,.25),vec3(.3,.68,1.),step(.63,regular)));
			EMISSION+=night*tint*(.21+.08*band)*wash*(1.-cone)*step(.39,regular);
		}
	} else if (stores && abs(face.y)<0.5){
		// Cut complete bays between corner piers. One full-height door
		// interrupts a glazed tile or brushed-metal kickboard.
		uv.y -= vertical.x - 0.5*vertical.y;
		bool side=abs(face.x)>0.5;
		float width=side?span.y:span.x;
		float along=uv.x-(side?center.y:center.x);
		float seed=room_lottery(floor(center)+face.xz);
		// One channel holds the store number and four face bits.
		// Do not put a second copy on the blank side of the block.
		float deck=round(paint.a*383.);
		float brand=floor(deck/16.);
		float side_bit=side?(face.x>.0?1.:2.):(face.z>.0?4.:8.);
		bool labelled=mod(floor(deck/side_bit),2.)>.5;
		float shop=room_lottery(floor(center*0.41)+face.xz*4.1);
		bool dwelling=tenancy>.5 && !labelled;
		if(labelled) {
			bool food=brand==0. || brand==2. || brand==3. || brand==7. || brand==8. || brand==10. || brand==14. || brand==18. || brand==21.;
			bool bottled=brand==1. || brand==11. || brand==16. || brand==23.;
			shop=food?shop*.421:(bottled?.436+shop*.267:.744+shop*.255);
		}
		// Keep the central door bay under the paired brass handles.
		float count=2.0*round((width-2.35)/mix(2.76,4.10,seed))+1.0;
		float pitch=(width-0.6)/count;
		float bay=along/pitch+count*0.5;
		float door=1.0-step(0.5,abs(floor(bay)-floor(count*0.5)));
		float kick=mix(0.36+0.32*seed,0.14,door);
		float seam=(0.5-abs(fract(bay)-0.5))*pitch;
		float edge=min(min(seam,min(uv.y-kick,2.68-uv.y)),abs(uv.y-2.19));
		float px=max(0.002,max(fwidth(uv.x),fwidth(uv.y)));
		float frame=smoothstep(-0.013-px,-0.013+px,edge)*step(abs(along),width*0.5-0.31);
		float pane=smoothstep(0.04-px,0.04+px,edge)*frame;
		float range_m=distance(point,CAMERA_POSITION_WORLD);
		float fine=1.0-smoothstep(22.0,73.0,range_m);
		vec3 view_ray=normalize(point-CAMERA_POSITION_WORLD);
		vec3 ray=reflect(view_ray,face);
		vec3 tint=mix(vec3(1.0,0.71,0.43),vec3(0.69,0.88,0.98),step(0.59,seed)*step(0.43,shop));
		vec3 light=art_color(tint);
		vec3 reflection=art_color(mix(gas_horizon,gas_sky,smoothstep(-0.11,0.26,ray.y)));
		reflection*=0.31+0.61*smoothstep(-0.13,0.18,ray.y);
		if(gas_rt && range_m<86.0 && pane>0.1){
			reflection=trace_city(point+face*0.21,ray,0.085);
		}
		vec3 room=light*(0.28+0.10*seed);
		float film=0.0;
		float reveal=1.0;
		if (range_m<73.0) {
			float dust=mineral_field(uv*vec2(15.7,2.3));
			vec3 coat=glass_condition(uv,vec2(seam,uv.y-kick),wet?1.:.0,distance(point,CAMERA_POSITION_WORLD));
			film=fine*(dust*(1.0-smoothstep(0.01,0.28,edge))+.63*coat.y);
			// The recessed frame, overhead fixtures and shop volume occupy
			// separate depths. Only trace the display through visible glass.
			vec2 slope=vec2(side?view_ray.z:view_ray.x,view_ray.y)/max(0.17,abs(dot(face,view_ray)));
			vec2 through=vec2(along,uv.y)+slope*0.091;
			float deep_bay=through.x/pitch+count*0.5;
			float rail=(0.5-abs(fract(deep_bay)-0.5))*pitch;
			float sill=min(through.y-kick,2.68-through.y);
			float wall=min(min(rail,sill),abs(through.y-2.19));
			reveal=mix(1.0,0.42+0.58*smoothstep(0.008,0.069,wall),fine);
			bool studio=false;
			if (pane>0.01 && dwelling) {
				// Two to three furnished rooms behind a continuous run of
				// glass. The fabric hangs just inside the reveal, in front
				// of the cabinets, lamps and the far wall.
				float facing=face.z-face.x;
				vec2 direct=slope*vec2(facing,1.);
				vec2 front=vec2(along*facing,uv.y);
				vec2 sheet=vec2(width/3.,2.827);
				float kind=tenancy-1.;
				float base=floor(kind*.25)*4.;
				vec2 rear=(front+direct*2.61)/sheet+vec2(.5,0.);
				float wing=floor(rear.x);
				float set_id=base+mod(kind+wing,4.);
				float cover=smoothstep(.0,.047,min(rear.y,1.-rear.y))*(1.-smoothstep(1.422,1.5,abs(rear.x-.5)));
				vec3 deep=window_layer(2.*set_id,vec2(fract(rear.x),rear.y),px*.31,mod(wing,2.)).rgb;
				vec3 interior=mix(vec3(.261,.231,.202),deep,cover);
				vec2 shelf=(front+direct*.98)/sheet+vec2(.5,0.);
				float row=floor(shelf.x);
				if(abs(row)>.5 && abs(row)<1.5){
					float furniture=base+mod(kind+row,4.);
					vec4 furniture_color=window_layer(2.*furniture+1.,vec2(fract(shelf.x),shelf.y),px*.31,mod(row,2.));
					interior=mix(interior,furniture_color.rgb,furniture_color.a);
				}
				vec2 fabric=(front+direct*.276)/sheet+vec2(.5,0.);
				float cell=floor(fabric.x);
				if(abs(cell)>.5 && abs(cell)<1.5){
					vec3 index=vec3(fract(fabric.x),1.-fabric.y,kind);
					float level=clamp(log2(max(1.,px*204.)),.0,7.);
					vec4 shade=textureLod(drapery,index,level);
					vec3 bright=shade.rgb*(.73+.27*night);
					room=mix(room,mix(art_color(interior),bright,shade.a),fine);
				}else{
					room=mix(room,art_color(interior),fine);
				}
			}else if (pane>0.01) {
				vec3 display=retail_space(vec2(along,uv.y),slope,width,shop,px,tint);
				float facing=face.z-face.x;
				vec2 street=vec2(along*facing,uv.y);
				// ShopDirectory.ISLAND determines the use of the rear bays.
				// Keep the actual branded merchandise in front of the display.
				float set_id=shop<.43?11.:(shop>.73?6.:9.);
				if(labelled){
					if(brand==0.||brand==7.)set_id=15.;
					if(brand==4.||brand==5.||brand==19.)set_id=13.;
					if(brand==8.||brand==10.)set_id=12.;
					if(brand==9.)set_id=1.;
					if(brand==6.)set_id=4.;
					if(brand==22.)set_id=0.;
				}
				studio=set_id>=8.;
				vec2 sheet=studio?vec2(4.,3.):vec2(4.24,2.82);
				vec2 behind=street+slope*vec2(facing,1.)*2.61;
				vec2 wall_uv=behind/sheet+vec2(.5,.0);
				float flip=mod(floor(wall_uv.x),2.);
				vec3 rear=window_layer(2.*set_id,vec2(fract(wall_uv.x),wall_uv.y),px*.34,flip).rgb;
				float back=smoothstep(.0,.24,min(behind.y,2.82-behind.y))*(1.-smoothstep(width*.44,width*.51,abs(behind.x)));
				display=mix(display,rear,(studio?.978:.82)*back);
				if(abs(floor(bay)-floor(count*.5))>.5){
					vec2 across=street+slope*vec2(facing,1.)*.98;
					vec2 rack=across/sheet+vec2(.5,.0);
					// A deeper shelf can transition to the next bay before
					// the counter. Mirror each layer at its own edges.
					float direction=mod(floor(rack.x),2.);
					rack.x=fract(rack.x);
					vec4 near_prop=window_layer(2.*set_id+1.,rack,px*.34,direction);
					float cover=1.-smoothstep(width*.46,width*.5,abs(across.x));
					display=mix(display,near_prop.rgb,near_prop.a*cover*(studio?.98:.86));
				}
				vec3 aisle=art_color(display);
				if(labelled) {
					aisle=show_goods(aisle*.73,brand,street,slope*vec2(facing,1.),width,pitch,px,night);
				}
				room=mix(room,aisle,fine);
			}
			if(!studio && !dwelling){
				vec2 pendant=uv+slope*0.59;
				pendant.x=(fract((pendant.x-(side?center.y:center.x))/pitch+count*0.5)-0.5)*pitch;
				pendant.y-=1.92+seed*0.21;
				float glow=exp(-5.0*length(pendant*vec2(1.0,0.77)));
				float shade=1.0-smoothstep(0.086,0.11,max(abs(pendant.x)+pendant.y*0.57,abs(pendant.y)));
				float wire=(1.0-smoothstep(0.007,0.013,abs(pendant.x)))*step(0.0,pendant.y);
				float fixture=1.0-smoothstep(0.018,0.03+px,length((pendant-vec2(0,-0.093))*vec2(0.25,1.0)));
				float chain=1.0-smoothstep(0.005,0.012+px,abs(pendant.x));
				float socket=interior_rect(pendant-vec2(0,0.11),vec2(0.036,0.023),px);
				room*=1.0-0.79*fine*max(socket,max(wire,chain*step(0.13,pendant.y)));
				room=mix(room,light*vec3(0.33,0.29,0.24),shade*fine);
				room+=light*(0.53*glow+fixture*1.35)*fine;
			}
			vec2 tile=uv*vec2(seed>0.45?5.0:1.66,seed>0.45?5.0:0.1);
			vec2 grout=1.0-smoothstep(vec2(0.0),vec2(0.039+px*3.0),0.5-abs(fract(tile)-0.5));
			float joint=max(grout.x,grout.y);
			float age=room_lottery(floor(tile)+center);
			c*=1.0+fine*(0.24*(age-0.5)-joint*0.42-dust*0.2);
		}
		vec3 metal=art_color(mix(vec3(0.12,0.18,0.19),vec3(0.63,0.47,0.29),step(0.67,seed)));
		c=mix(c,metal*(0.83+grains+0.47*smoothstep(0.0,0.024,edge)),frame);
		c=mix(c,art_color(vec3(0.059,0.127,0.152)),pane);
		float glint=pow(1.0-clamp(dot(face,ray),0.0,1.0),3.0);
		float frost=step(2.19,uv.y)*0.21;
		float lit=labelled?1.:step(0.165,seed);
		float visible=mix(0.91,mix(0.24,1.19,lit),night);
		if(dwelling)visible*=mix(.974,.761,night);
		EMISSION=pane*mix(room*visible,reflection,0.31+glint*0.56)*(1.0-film*0.36+frost)*reveal;
		float strip=1.0-smoothstep(0.011,0.018+px,abs(uv.y-2.80));
		float soffit=smoothstep(2.72,2.91,uv.y)*(1.0-smoothstep(2.93,3.09,uv.y));
		EMISSION+=(art_color(paint.rgb)*soffit*0.17+light*strip*0.68)*night*lit;
		METALLIC=0.63*frame*(1.0-pane);
		ROUGHNESS=mix(0.57,0.13+film*0.29+frost,pane);
		float pull=(1.0-smoothstep(0.013,0.021+px,abs(fract(bay)*pitch-0.16)))*
			(1.0-smoothstep(0.21,0.22+px,abs(uv.y-1.23)))*door*fine;
		c=mix(c,art_color(vec3(0.87,0.77,0.54)),pull);
		EMISSION*=1.0-0.84*pull;
		METALLIC+=0.66*pull;
		float profile=frame*(1.0-pane);
		float proud=0.013*profile+0.019*pull+grains*(1.0-pane)*0.002;
		vec3 u=cross(dFdy(VERTEX),NORMAL);
		vec3 v=cross(NORMAL,dFdx(VERTEX));
		float det=dot(dFdx(VERTEX),u);
		vec3 slope=(u*dFdx(proud)+v*dFdy(proud))*sign(det)/max(0.000001,abs(det));
		NORMAL=normalize(NORMAL-0.57*fine*slope);
	}
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	if(!stores){
		if(abs(face.y)<.5 && vertical.x>3.1 && min(span.x,span.y)>.85 && paint.a>.59){
			bool grille=vertical.y>.7 && vertical.x>4.;
			if(grille || (vertical.y<.55 && min(span.x,span.y)>2.4)){
				bool side=abs(face.x)>.5;
				vec2 dim=vec2(side?span.y:span.x,vertical.y);
				float choice=room_lottery(floor(center*.817)+vec2(.113,1.9));
				clad_edge(vec2(uv.x-(side?center.y:center.x),point.y-vertical.x),
					plaster_dx,plaster_dy,dim,choice,grille,art_color(paint.rgb),wet,
					c,METALLIC,ROUGHNESS,profile_height);
			}
		}
		vec3 xv=dFdx(VERTEX),yv=dFdy(VERTEX);
		vec3 right_v=cross(yv,NORMAL),up_v=cross(NORMAL,xv);
		float area_v=dot(right_v,xv);
		vec3 gradient=(right_v*dFdx(profile_height)+up_v*dFdy(profile_height))*sign(area_v)/max(.0000001,abs(area_v));
		NORMAL=normalize(NORMAL-.68*gradient*inversesqrt(1.+dot(gradient,gradient)));
	}
#endif
	ALBEDO=c*(0.64+0.36*smoothstep(0.02,0.88,stores ? point.y-vertical.x+0.5*vertical.y : point.y));
	if(gas_city_power.x>.5){
		float current=city_supply(point);
		EMISSION*=mix(.021,1.27,current);
		ALBEDO*=mix(.411,1.,current);
	}
}
