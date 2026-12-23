shader_type spatial;

#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/interior.gdshaderinc"
#include "res://scripts/night_floors.gdshaderinc"
global uniform vec4 gas_sun;
global uniform vec3 gas_sky;
global uniform vec3 gas_horizon;
global uniform vec4 gas_front;
uniform sampler2D cladding:repeat_enable,filter_linear_mipmap_anisotropic;

varying vec3 p;
varying vec3 f;
varying vec3 world;
varying flat vec4 lamp;
varying flat vec3 eye;

void vertex(){
	p=VERTEX;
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
		lit+=(sky*(.27+.526*rim)+office)*lateral;
		albedo*=.186;
		alloy=.211;
		rough=.159;
	}else if(part==14){
		// Reflective metal-backed curved glass between the silver ribs.
		float facet=.233+.767*smoothstep(.0,.52,reflected.y);
		lit+=sky*facet*(.433+.6*rim)+light*(.028+.131*rim)*night;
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
		lit+=glass*(spec*.65+room*(.032+night*floor_lamp)*(.48+.52*sight));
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
	// The underside is in eave shadow and the upper surface is unlit roof
	// membrane, even when the perimeter diffuser below it is on.
	float deck=smoothstep(.62,.88,abs(f.y));
	albedo*=1.-.63*deck*night;
	alloy*=1.-.75*deck;
	rough+=.151*deck;
	lit*=1.-.53*deck*night;
	SPECULAR=.36-.153*deck;
	ALBEDO=albedo;
	EMISSION=lit*feed*(.417+.583*fade);
	METALLIC=alloy;
	ROUGHNESS=rough*(1.-.29*gas_front.y);
}
