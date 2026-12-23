shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
global uniform vec4 gas_sun;

// Needle pivots and display rectangles match traffic_cabins.py.
// Speed in mph, shaft fraction, gear (-1 for reverse), ignition.
OBJECT_VALUE vec4 readings = vec4(0.);
uniform int deck = 0;
uniform vec4 backlight : source_color = vec4(.21,.49,1.,1.);
varying flat int material_id;
varying vec3 pos;

void vertex(){
	bool single = deck==1 || deck==5;
	vec3 flag=COLOR.rgb;
	material_id=min(flag.r,min(flag.g,flag.b))>.998?7:0;
	if (flag.r+flag.g+flag.b>0.98 && min(flag.r,min(flag.g,flag.b))<.003) {
		int tag=0;
		if (flag.r>.998) tag+=1;
		if (flag.g>.998) tag+=2;
		if (flag.b>.998) tag+=4;
		material_id=tag;
	}
	// Only the faces with the reserved red or green ID rotate.
	if (material_id==1 || material_id==2) {
		vec2 hub=vec2(single?-.4256:(material_id==1?-.5066:-.3446),.939);
		float t=clamp(material_id==1?readings.x/160.:readings.y,0.,1.);
		float angle=PI*(1.25-1.5*t);
		mat2 turn=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
		VERTEX.xy=hub+turn*(VERTEX.xy-hub);
		NORMAL.xy=turn*NORMAL.xy;
	}
	pos=VERTEX;
}

float segment(vec2 p,vec2 size,float aa){
	vec2 d=abs(p)-size;
	return 1.-smoothstep(.034-aa,.058+aa,length(max(d,vec2(.0))));
}

float digit(vec2 p,int n,float aa) {
	// Each pair of vertical segments and each horizontal bar can be
	// evaluated once. Sparse spacing keeps their bevels separated.
	int bits=0;
	if(n==0) bits=63;
	if(n==1) bits=6;
	if(n==2) bits=91;
	if(n==3) bits=79;
	if(n==4) bits=102;
	if(n==5) bits=109;
	if(n==6) bits=125;
	if(n==7) bits=7;
	if(n==8) bits=127;
	if(n==9) bits=111;
	if(n==-1) bits=80;
	int h=p.y>.43?1:(p.y<-.43?8:64);
	int v=p.x>.0?(p.y>0.?2:4):(p.y>0.?32:16);
	float flat_bar=segment(vec2(p.x,abs(p.y)-step(.43,abs(p.y))*.86),vec2(.302,.025),aa);
	float side=segment(vec2(abs(p.x)-.396,abs(p.y)-.43),vec2(.025,.332),aa);
	return max((bits&h)!=0?flat_bar:0.,(bits&v)!=0?side:0.);
}

float number(vec2 p,float value,float aa) {
	float slot=round(p.x/1.21);
	int n=int(floor(value/pow(10.,1.-slot)+.0001));
	float visible=step(abs(slot),1.);
	visible*= (n==0 && slot<.5) ? 0.:1.;
	return visible*digit(vec2(p.x-1.21*slot,p.y),n%10,aa);
}

float figures(vec2 p,float value,float aa){
	p.x+=(value<99.5?.605:0.)+(value<9.5?.605:0.);
	return number(p,round(value),aa);
}

float printed_scale(vec2 xy,float pixel){
	bool single=deck==1 || deck==5;
	bool rpm=xy.x>-.4256 && !single;
	vec2 p=xy-vec2(single?-.4256:(rpm?-.3446:-.5066),.939);
	float ring=single?.067:.043;
	float divisions=rpm?7.:8.;
	float angle=atan(p.x,p.y+.0000001);
	float index=round(clamp(angle/(1.5*PI)+.5,0.,1.)*divisions);
	float at=(index/divisions-.5)*1.5*PI;
	vec2 label=p-ring*vec2(sin(at),cos(at));
	vec2 size=single?vec2(.0044,.0051):vec2(.0033,.0039);
	float coverage=figures(label/size,rpm?index:20.*index,clamp(pixel/size.y,.03,.31));
	return coverage*(1.-smoothstep(.0012,.0047,pixel));
}

vec3 display_panel(vec2 xy,vec3 glow,float pixel) {
	float width=deck==4?.188:((deck==1 || deck==5)?.147:.164);
	vec2 uv=vec2(xy.x/width,(xy.y-.906)/.0895);
	vec3 ink=vec3(.008,.019,.037)+glow*(.023+.047*(.5+.5*uv.y));
	float bar=smoothstep(.506,.541,uv.y)*(1.-smoothstep(.73,.76,uv.y));
	float cell=(uv.x+.88)/1.76;
	float level=step(.0,cell)*step(cell,1.)*bar;
	float step_at=floor(cell*26.)/26.;
	vec3 lamp=mix(glow,vec3(1.,.067,.024),step(.79,step_at));
	level*=mix(.106,1.41,1.-step(readings.y,step_at));
	level*=mix(step(.155,fract(cell*26.)),.845,smoothstep(.002,.01,pixel));
	ink+=lamp*level;
	float aa=clamp(pixel/.033,.005,.46);
	// The readout matches the HUD rounding. A smaller separate window
	// shows the shifting transmission and a lower-case r for reverse.
	vec2 dial=vec2((xy.x+.029)/.029,(xy.y-.9)/.036);
	float pace=figures(dial,readings.x,aa);
	float gear=digit(vec2((uv.x-.61)*9.,(uv.y+.056)*3.326),int(readings.z),aa);
	float border=1.-smoothstep(.005,.029,abs(max(abs(uv.x-.61)-.134,abs(uv.y+.056)-.381)));
	float base=(1.-smoothstep(.008,.036,abs(uv.y+.638)))*step(abs(uv.x),.875);
	float slant=uv.x+.21*uv.y;
	ink+=glow*(.58*border+base*.59+.035*smoothstep(.12,.88,cos(slant*34.)));
	ink+=vec3(.82,.91,1.)*pace+glow*gear*1.52;
	return mix(ink,glow*.13,smoothstep(.008,.021,pixel));
}

void fragment(){
	float pixel=max(length(dFdx(pos)),length(dFdy(pos)));
	vec3 paint=art_color(COLOR.rgb);
	float night=1.-smoothstep(.06,.73,gas_sun.w);
	float ignition=readings.w;
	vec3 shine=backlight.rgb;
	float energy=mix(.79,1.18,night)*ignition;
	float metal=smoothstep(.323,.69,COLOR.g);
	float glass=.0;
	vec3 output_light=vec3(0.);
	if(material_id==7){
		float ink=printed_scale(pos.xy,pixel);
		vec2 center=vec2(deck==1||deck==5?-.4256:(pos.x>-.4256?-.3446:-.5066),.939);
		float turned=.004*cos(length(pos.xy-center)*2184.)*(1.-smoothstep(.0007,.0016,pixel));
		paint=vec3(.009,.014,.025)+turned+vec3(.61,.71,.79)*ink;
		metal=.0;
		output_light=ink*mix(vec3(.77,.815,.86),shine,.31)*energy;
		glass=.91;
	}else if(material_id==4){
		glass=1.;
		paint=vec3(.012,.024,.049);
		output_light=display_panel(pos.xy,shine,pixel)*energy;
	}else if(material_id!=0){
		bool alert=material_id==5 || material_id==1 || material_id==2;
		vec3 tint=alert?vec3(1.,.037,.004):(material_id==3?vec3(.796,.884,.971):shine);
		paint=tint*(alert?.65:.49);
		output_light=tint*energy*(alert?1.52:.96);
		metal=.0;
	}
	ALBEDO=paint*.78;
	EMISSION=output_light+paint*(.083+.16*night);
	METALLIC=metal*.81;
	ROUGHNESS=mix(.47,.172,max(metal,glass));
	CLEARCOAT=.89*glass;
	CLEARCOAT_ROUGHNESS=.143;
}
