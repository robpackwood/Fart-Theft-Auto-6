shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/room_hit.gdshaderinc"
#include "res://scripts/window_sets.gdshaderinc"
#include "res://scripts/night_floors.gdshaderinc"
uniform sampler2D salt : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deck_paint : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool online=true;
global uniform vec4 gas_sun;
global uniform vec4 gas_front;
varying vec3 panel;
varying vec3 face;
varying flat vec4 module_data;
varying flat vec3 eye;

void vertex(){
	module_data=INSTANCE_CUSTOM;
	int code=int(UV2.x+.5);
	if(code>=21 && code!=21+int(INSTANCE_CUSTOM.y+.5))VERTEX=vec3(0.);
	if(code==19){
		// Counter-rotating blades turn under stationary cowls and guards.
		float sign_z=sign(VERTEX.z);
		vec2 pivot=vec2(.0,sign_z*2.251);
		float angle=(INSTANCE_CUSTOM.x+sign_z*(online?TIME*(2160./3600.):.0))*TAU;
		mat2 turn=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
		VERTEX.xz=pivot+turn*(VERTEX.xz-pivot);
		NORMAL.xz=turn*NORMAL.xz;
	}
	panel=VERTEX;
	face=NORMAL;
	eye=transpose(mat3(MODEL_MATRIX))*(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz);
}

void fragment(){
	int part=int(UV2.x+.5);
	float night=1.-smoothstep(.01,.55,gas_sun.w);
	float rain=gas_front.y;
	float salt_id=module_data.x;
	float uptime=online?1.:.0;
	float run=abs(face.z)>.58?panel.x:panel.z;
	vec2 plane=abs(face.y)>.63?panel.xz:vec2(run,-panel.y);
	vec3 chips=texture(salt,plane*vec2(.273,.193)+salt_id).rgb;
	vec3 coat=texture(deck_paint,plane*.536+salt_id).rgb;
	float wear=clamp(chips.g*.947+.566*coat.g,.0,1.);
	float rust=smoothstep(.561,.893,chips.b);
	float px=max(.0001,length(fwidth(plane)));
	float grime=rust*.233+wear*.272+.188*(.54-coat.r);
	vec3 paint=art_color(COLOR.rgb);
	float metal=.361;
	float rough=.386;
	vec3 light=vec3(.0);
	if(part==15 || part==16){
		float reflection=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),2.);
		float top=step(3.,panel.y);
		float pane_id=floor(panel.x*.8+5.);
		float suite=floor(pane_id*.5);
		float key=fract(salt_id+suite*.4312+.784*top);
		float lit=(.064+step(.327,key)*.69)*uptime;
		vec3 lamp=mix(vec3(.533,.863,1.),vec3(1.,.827,.579),step(.549,key));
		if(part==15){
			// One view spans two panes of the industrial ribbon window.
			vec2 coord=vec2((panel.x+6.245)*.80064,(panel.y-mix(1.437,6.127,top))/1.637+.5);
			vec2 pane=vec2(fract(coord.x*.5),clamp(coord.y,.0,1.));
			vec3 ray=panel-eye;
			vec2 slope=ray.xy/max(.073,abs(ray.z))*vec2(.589,.899);
			vec3 inside=office_view(pane,slope,vec3(.0,2.,key),.736,vec2(px*.8,px*.611));
			light=art_color(inside)*art_color(lamp)*(.073+lit*(.392+night));
		}else{
			// Wired glass in the entrance, with emergency illumination.
			vec2 grid=vec2(panel.x+panel.y,panel.x-panel.y)*7.;
			vec2 wire=abs(fract(grid)-.5);
			float weave=(1.-smoothstep(.013,.064,min(wire.x,wire.y)))*(1.-smoothstep(.003,.038,px));
			light=mix(vec3(.527,.133,.044),vec3(.087,.525,.496),uptime);
			light*=mix(.33,.9,night)*(.67+.29*sin(panel.y*2.))*(1.-weave*.582);
		}
		light*=1.-grime-.463*reflection;
		paint*=.482+reflection*.45;
		rough=.149+grime*.242;
		metal=.226;
	}else if(part==10 || part==9 || part==17){
		if(part==17)paint=mix(art_color(vec3(1.,.164,.036)),art_color(vec3(.176,.97,.669)),uptime);
		float supply=part==10?max(.066,uptime):1.;
		if(module_data.z>.5)supply=max(.49,supply);
		light=paint*(.63+1.13*night)*supply;
		rough=.276;
		metal=.057;
	}else if(part==18){
		paint*=.68+.721*texture(aggregate,plane*.216).rgb;
		paint*=1.-grime;
		rough=.784;
		metal=.0;
	}else if(part==7 || part>=21){
		paint*=1.-.553*grime;
		light+=paint*.066;
		metal=.062;
	}else{
		if(part==14){
			float rib=abs(fract(plane.x*4.17)-.5);
			float ridge=(1.-smoothstep(.052,.143,rib))*(1.-smoothstep(.041,.236,px));
			float n=mod(module_data.y,4.);
			if(module_data.w>.5 && abs(panel.x)>4.14){
				paint=mix(art_color(vec3(.11,.353,.356)),paint,step(.5,n));
				paint*=1.-.49*step(1.5,n)*(1.-step(2.5,n));
			}
			paint*=1.-.28*ridge;
		}
		if(part==20){
			float t=(panel.x+panel.y*.73)*1.373;
			float aa=clamp(fwidth(t),.001,.389);
			paint=mix(paint,art_color(vec3(.098,.103,.098)),smoothstep(.232-aa,.232+aa,abs(fract(t)-.5)));
		}
		vec3 oxidation=art_color(mix(vec3(.331,.115,.047),vec3(.733,.478,.219),chips.r));
		paint=mix(paint,oxidation,wear*.772);
		paint*=1.-grime*.667;
		metal=(part==3?.782:.347)*(1.-wear*.62);
		rough+=wear*.31+.094*chips.r;
	}
	if(module_data.w>.5 || module_data.z>.5){
		float footer=panel.y+mix(7.605,4.825,module_data.z);
		paint*=.46+.54*smoothstep(.0,.983,footer);
		float lamp_x=abs(panel.x);
		float lamp_y=panel.y-mix(-.311,2.641,module_data.z);
		float wash=(1.-smoothstep(1.117,4.94,lamp_x))*exp(-abs(lamp_y)*.559);
		light+=paint*night*wash*vec3(1.,.726,.417)*max(module_data.z*.676,uptime);
	}
	ALBEDO=paint*(1.-.251*rain);
	METALLIC=metal;
	ROUGHNESS=clamp(rough-.215*rain,.134,.89);
	EMISSION=light+paint*night*.04;
}
