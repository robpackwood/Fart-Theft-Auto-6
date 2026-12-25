shader_type spatial;

#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/interior.gdshaderinc"
#include "res://scripts/night_floors.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
global uniform vec4 gas_front;
uniform sampler2D cladding:repeat_enable,filter_linear_mipmap_anisotropic;

uniform sampler2DArray sky_lamps : filter_linear_mipmap, repeat_disable;
varying flat vec2 housing;
varying vec3 p;
varying vec3 f;
varying vec3 world;
varying flat vec4 lamp;
varying flat vec3 eye;

void vertex(){
	p=VERTEX;
	housing=vec2(round((1.-COLOR.a)*16.)-1.,length(MODEL_MATRIX[1].xyz));
	f=NORMAL;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	lamp=INSTANCE_CUSTOM;
	eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}

void fragment(){
	int part=int(UV2.x+.5);
	vec2 plane=abs(f.y)>.76?p.xz:vec2(abs(f.x)>abs(f.z)?p.z:p.x,p.y);
	vec2 dx=fwidth(plane);
	float range_m=distance(CAMERA_POSITION_WORLD,world);
	float day=clamp(gas_sun.w,.0,1.);
	float night=1.-smoothstep(.0,.48,day);
	float feed=city_supply(world);
	vec3 light=art_color(lamp.rgb);
	vec3 metal=texture(cladding,plane*.541).rgb;
	vec3 albedo=art_color(COLOR.rgb)*(.942+.116*metal.r-.28*metal.g);
	vec3 lit=vec3(0.);
	float rough=.481+.17*metal.b;
	float alloy=.294;
	vec3 reflected=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec3 sky=mix(gas_horizon,gas_sky,smoothstep(.0,.6,reflected.y));
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
	float fade=1.-smoothstep(264.,970.,range_m);
	vec3 reflected_glass=vec3(0.);
	if(part>=17 || part==4 || part==15 || part==12 || part==13 || part==14){
		// Match the building glazing. Gas sky colors are stored in display
		// space. A window reflecting the street must remain dark in sunlight.
		sky=art_color(sky)*mix(.173,1.,smoothstep(-.23,.12,reflected.y));
		if(gas_rt && range_m<112.){
			vec3 glass=trace_city(world+reflected*.117,reflected,.119);
			sky=mix(sky,glass,.943*(1.-smoothstep(65.,112.,range_m)));
		}
		sky*=vec3(.726,.839,.947);
	}
	if(part==12 || part==13){
		// Single continuous rooms behind the physical 6-bay mullion grid.
		bool fm=part==12;
		vec2 size=fm?vec2(6.912,2.207):vec2(6.942,2.028);
		vec2 start=(plane-vec2(.0,fm?2.516:2.657))/size+.5;
		vec3 dir=p-eye;
		vec2 skew=vec2(abs(f.x)>abs(f.z)?dir.z:dir.x,dir.y)/max(.25,abs(dot(dir,f)));
		vec2 aa=max(dx/size,vec2(.0001));
		float near_view=1.-smoothstep(.044,.239,max(aa.x,aa.y));
		vec3 inside=fitted_office(clamp(start,vec2(.001),vec2(.999)),skew*vec2(.53,1.14)*near_view,
			vec3(.0,1.,.173),fm?8.:14.,aa);
		float lateral=1.-smoothstep(.53,.8,abs(f.y));
		vec3 wash=fm?vec3(.91,.93,1.):vec3(1.,.92,.708);
		vec3 office=art_color(inside)*wash*(.08+night*1.09)*(.93-.6*rim);
		reflected_glass+=sky*(.27+.526*rim)*lateral;
		lit+=office*lateral;
		albedo*=.186;
		alloy=.211;
		rough=.159;
	}else if(part==16){
		// Weathered copper. Water streaks run down the dome between ribs,
		// with exposed bronze at the drip edge and top of the flashing.
		float streak=texture(cladding,p.xz*vec2(.79,.65)+.437).g;
		float bloom=smoothstep(.22,.78,metal.b*.91+streak*.79+.27*abs(f.y));
		vec3 brass=art_color(vec3(.64,.372,.18));
		albedo=mix(brass*.65,albedo*(.91+.49*metal.r),bloom);
		alloy=mix(.83,.314,bloom);
		rough=mix(.339,.668,bloom);
		float pool=pow(max(.0,cos(12.*atan(p.x,p.z+.0001))*.5+.5),1.5);
		lit+=night*albedo*vec3(1.,.894,.658)*(.33+1.26*pool)*exp(-.814*abs(p.y-3.64));
		lit+=sky*(.06+.146*rim);
	}else if(part==17 || part==18){
		// Recess the two rooms inside the bay. Darken the return
		// facing away from the main source.
		bool garden=part==18;
		bool side=abs(f.x)>abs(f.z);
		vec2 size=garden?vec2(side?6.149:6.94,2.348):vec2(side?5.92:6.61,2.33);
		vec2 start=(plane-vec2(.0,garden?2.608:2.99))/size+.5;
		vec3 dir=p-eye;
		vec2 skew=vec2(side?dir.z:dir.x,dir.y)/max(.25,abs(dot(dir,f)));
		vec2 aa=max(dx/size,vec2(.0001));
		float close_up=1.-smoothstep(.045,.211,max(aa.x,aa.y));
		vec3 inside=fitted_office(clamp(start,vec2(.001),vec2(.999)),
			skew*vec2(.52,1.17)*close_up,vec3(.0,1.,lamp.a),garden?24.:28.,aa);
		float side_light=(side?.729:1.)*(1.-smoothstep(.51,.78,abs(f.y)));
		vec3 bulb=garden?vec3(.936,1.,.867):vec3(1.,.811,.617);
		vec3 room=art_color(inside)*bulb*(.243+night*.853)*(.934-.692*rim);
		lit+=side_light*room;
		reflected_glass+=side_light*sky*(.24+.56*rim);
		albedo*=.17;
		rough=.131;
		alloy=.276;
	}else if(part==19){
		// Translucent panes in the vaulted roof, with light falling off
		// into the ridge vent. The arched ends have a shallow internal veil.
		float canopy=1.-smoothstep(3.74,6.394,p.y);
		float fern=texture(cladding,vec2(p.x+p.z,p.y)*.231).b;
		float silhouette=.58+.2*smoothstep(.4,.61,fern)+.22*canopy;
		vec3 veil=vec3(.472,.416,.256)*silhouette;
		reflected_glass+=sky*(.218+.552*rim);
		lit+=veil*(.152+canopy*.42)*night*(1.-.69*rim);
		albedo*=.521;
		alloy=.391;
		rough=.212;
	}else if(part==20){
		float radial=atan(p.x,p.z+.0001)*1.909859;
		float aa=min(.5,length(fwidth(p.xz))*.712);
		float pane=1.-smoothstep(.408-aa*.5,.457+aa*.5,abs(fract(radial)-.5));
		float reveal=smoothstep(1.643,1.81,p.y)*(1.-smoothstep(3.011,3.264,p.y));
		float up=pow(clamp((p.y-1.6)/1.58,.0,1.),1.46);
		vec3 bulb=vec3(1.,.738,.483)*(.127+.431*up);
		// Each of the twelve drum bays is lit through fluted glass.
		float flute=1.-smoothstep(.136,.311,aa*7.);
		float etch=1.-.184*flute*smoothstep(.28,.483,abs(fract(7.*radial)-.5));
		float sill=1.-.572*smoothstep(.016,.079,abs(p.y-2.937));
		float face=fract(floor(radial)*.6281+lamp.w*.253);
		vec3 warm=bulb*(.89+.291*face+.38*sill)*etch;
		reflected_glass+=sky*(.228+.624*rim);
		lit+=(night+.086)*pane*reveal*warm*(1.-.7*rim);
		alloy=.362;
		rough=.151;
		albedo*=.31;
	}else if(part==14){
		// Reflective metal-backed curved glass between the silver ribs.
		float facet=.233+.767*smoothstep(.0,.52,reflected.y);
		reflected_glass+=sky*facet*(.412+.52*rim);
		lit+=light*(.028+.131*rim)*night;
		albedo*=.284;
		alloy=.481;
		rough=.136;
	}else if(part==4 || part==15){
		// Reflect the skyline over a recessed, illuminated observation room.
		vec2 loc=(plane-vec2(.0,1.42))*vec2(1.164,.432);
		float bays=3.;
		if(part==15){
			// The tall return spans three panes. Across the broad screen
			// the seven panes divide into two rooms at the fourth mullion.
			if(abs(f.x)>.8){
				loc.x=(plane.x-sign(plane.x)*1.989)*.971+1.5;
			}else{
				loc.x=plane.x+3.5;
				bays=loc.x<4.?4.:3.;
			}
		}
		vec2 win=fract(loc);
		vec2 a=clamp(fwidth(loc),vec2(.002),vec2(.81));
		vec2 edge=abs(fract(loc)-.5);
		vec2 pane=1.-smoothstep(vec2(.456)-.5*a,vec2(.474)+.5*a,edge);
		float glass=pane.x*pane.y;
		float left=part==15?(bays<3.5 && abs(f.x)<.8?4.:0.):floor(loc.x/3.)*3.;
		float group=fract(floor(loc.y)*.614+left*.127+lamp.w+f.z*.143+f.x*.178);
		float floor_lamp=.071+.451*smoothstep(.163,.35,group);
		float blind=1.-smoothstep(.097,.294+a.y,abs(fract(loc.y)-.681));
		float sight=pow(1.-rim,2.);
		vec3 interior=mix(light,vec3(1.,.706,.481),.34+.42*group);
		vec3 spec=sky*(.32+.7*rim)*smoothstep(-.42,.0,reflected.y);
		vec3 room=interior*(.37+blind*.62);
		float detail=(1.-smoothstep(64.,183.,range_m))*(1.-smoothstep(.04,.136,max(a.x,a.y)));
		if(detail>.001 && abs(f.y)<.7 && glass>.001){
			vec3 dir=p-eye;
			vec2 skew=vec2(abs(f.x)>abs(f.z)?dir.z:dir.x,dir.y)/max(.25,abs(dot(dir,f)));
			float tenant=fract(31.93*group+lamp.w);
			vec2 space=vec2((loc.x-left)/bays,win.y);
			vec2 drift=skew*vec2(2.09/bays,1.016);
			vec3 fitted=office_view(clamp(space,vec2(.001),vec2(.999)),drift,vec3(left,bays,tenant),group,a);
			room=mix(room,art_color(fitted)*mix(vec3(1.),interior,.38)*1.515,detail);
		}
		reflected_glass+=glass*spec*.65;
		lit+=glass*room*(.032+night*floor_lamp)*(.48+.52*sight);
		albedo*=.17+.42*glass;
		rough=.164+.127*(1.-glass);
		alloy=.236;
	}else if(part==5 || part==6){
		float intensity=(part==5?1.39:.73)*(.774+.43*lamp.a);
		lit+=light*intensity*(.123+night*1.14)*(.22+.78*(1.-abs(f.y)));
		albedo*=.18;
		rough=.263;
	}else if(part==7){
		float blink=smoothstep(.873,.998,cos(TIME*3.117+lamp.w*6.28));
		lit+=vec3(1.,.047,.018)*(.73+night*1.52+blink*2.72);
	}else if(part==8){
		float rib=smoothstep(.15,.36,abs(fract(plane.y*4.4)-.5));
		float grille=mix(.5,rib,1.-smoothstep(.045,.119,dx.y));
		albedo*=.15+.86*grille;
		alloy=.562;
		lit+=night*light*(.018+.043*grille);
	}else if(part==11){
		// Keep the station numerals warm white independently of the amber trim.
		lit+=vec3(1.,.872,.684)*(.369+night*1.682);
		albedo*=.472;
		rough=.306;
	}else if(part==10){
		lit+=mix(albedo,light,.49)*night*(.17+.397*smoothstep(2.,7.7,p.y));
		alloy=.556;
	}else{
		float profile=exp(-1.7*abs(p.y-1.44))+.86*exp(-1.2*abs(p.y-4.148));
		float crown_wash=night*(.053+.38*profile)*(.35+.65*abs(f.z));
		lit+=albedo*light*crown_wash;
		if(part==3 || part==9){
			alloy=.73;
			rough=.308+.19*metal.b;
			lit+=sky*rim*.192;
		}
	}
	// At a distance a lamp's metal backing can cover more samples than
	// its diffuser. Filter the emitter across both using a depth-checked
	// elevation of the original Blender model. Keep obstruction beacons,
	// moving rooms and the dusk cycle independent.
	float clip_w=abs((PROJECTION_MATRIX*vec4(VERTEX,1.)).w);
	float pixel=2.*clip_w/max(.0001,VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1][1])*housing.y);
	float soften=smoothstep(.036,.147,pixel);
	if(soften>.0 && housing.x>=0.){
		vec3 n=abs(f.y)>.71 ? eye-p : f;
		bool x_face=abs(n.x)>abs(n.z);
		float side=x_face?n.x:n.z;
		float index=housing.x*4.+(x_face?.0:2.)+(side<.0?1.:.0);
		vec2 uv=vec2(.5+(x_face?p.z:p.x)/8.,p.y/12.);
		float depth=(x_face?p.x:p.z)*sign(side);
		float lod=clamp(log2(max(1.,pixel*32.)),0.,6.);
		vec4 area=textureLod(sky_lamps,vec3(uv,index),lod);
		float source=area.r+area.g;
		float reach=abs((8.*area.b/max(.001,source)-4.)-depth);
		float allow=1.-smoothstep(.31+pixel,.64+1.6*pixel,reach);
		float scale=allow*(1.-.59*abs(f.y))/max(.6,area.a);
		if(part==5 || part==6 || part==11){
			lit*=1.-soften;
			albedo=mix(albedo,vec3(.057),soften);
		}
		vec3 strip=light*1.39*(.774+.43*lamp.a)*(.123+night*1.14);
		vec3 numbers=vec3(1.,.872,.684)*(.369+night*1.682);
		// Gentle curves in 97.3 leave a much smaller gap than the lamps.
		// Compensate for the bright fringe from the display transfer.
		float mark=area.g;
		if(housing.x==5.){
			float ink=textureLod(sky_lamps,vec3(uv,index),max(.0,lod-.42)).g;
			float glyph=smoothstep(.18,.81,ink);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
			glyph*=glyph;
#endif
			mark=mix(glyph,area.g,smoothstep(.22,.52,pixel));
		}
		lit+=soften*scale*(strip*area.r+numbers*mark);
	}
	// The underside is in eave shadow and the upper surface is unlit roof
	// membrane, even when the perimeter diffuser below it is on.
	float deck=smoothstep(.62,.88,abs(f.y));
	albedo*=1.-.63*deck*night;
	alloy*=1.-.75*deck;
	rough+=.151*deck;
	lit*=1.-.53*deck*night;
	SPECULAR=.36-.153*deck;
	ALBEDO=albedo;
	EMISSION=lit*feed*(.417+.583*fade)+reflected_glass;
	METALLIC=alloy;
	ROUGHNESS=rough*(1.-.29*gas_front.y);
}
