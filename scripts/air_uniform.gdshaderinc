// Five columns per glyph, six rows. Read from the back of a moving shirt.
float block_letters(vec2 uv) {
	vec2 p=uv*vec2(30.,6.);
	if(any(lessThan(p,vec2(.0))) || any(greaterThanEqual(p,vec2(30.,6.))))return .0;
	int letter=int(p.x)/5;
	int x=int(p.x)%5;
	int k=int(p.y);
	int bits=0;
	if(letter==0)bits=(k==0||k==3)?14:(k<3?9:8);
	if(letter==1)bits=(k==0||k==5)?6:9;
	if(letter==2)bits=k==5?15:8;
	if(letter==3)bits=(k==0||k==5)?14:4;
	if(letter==4)bits=(k==0||k==5)?7:8;
	if(letter==5)bits=(k==0||k==5)?15:(k==2?14:8);
	return float((bits>>(4-x))&1);
}
float uniform_panel(vec2 p,vec2 half_size) {
	vec2 h=abs(p)-half_size;
	return 1.-smoothstep(-.0012,.0012,max(h.x,h.y));
}

// Coordinates are in badge radii. Fold each wedge onto one straight
// edge to keep the five points crisp, including the two lower ones.
float badge_star(vec2 p) {
	float a=mod(atan(p.x,p.y+.00001)+.62831853,1.25663706)-.62831853;
	float d=length(p)*(cos(a)+3.07768*abs(sin(a)));
	return 1.-smoothstep(.83,1.14,d);
}

float shield_edge(vec2 p) {
	p.x=abs(p.x);
	float tip=max(-p.y,p.x*.55-p.y*.81);
	float sides=max(p.x+.23*max(-p.y,.0),p.y+p.x*.139);
	return max(sides,tip);
}

vec3 air_shirt(vec3 p,int detail,vec3 base,float fabric_noise,float close,inout float metal) {
	float h=p.y;
	float x=abs(p.x);
	vec3 navy=art_color(vec3(.091,.146,.232));
	vec3 twill=art_color(vec3(.151,.238,.347));
	vec3 black=art_color(vec3(.042,.055,.075));
	vec3 gold=art_color(vec3(.968,.728,.305));
	vec3 ivory=art_color(vec3(.94,.918,.803));
	vec3 result=twill;
	if(detail==6 || detail==11){
		// The patch follows the outward curve of the sleeve, leaving
		// the armpit and the back of the arm free of duplicated insignia.
		vec2 badge=vec2((p.z+.023)/.051,(.316-x)/.059);
		float edge=shield_edge(badge);
		float patch=(1.-smoothstep(.967,1.037,edge))*smoothstep(1.306,1.345,h);
		float thread=1.-smoothstep(.019,.077,abs(edge-.838));
		float emblem=badge_star(badge*1.68);
		result=mix(twill,black,patch);
		result=mix(result,gold,patch*max(thread*.81,emblem));
		float tuck=1.-smoothstep(.001,.004,abs(x-.538));
		if(detail==11)result=navy*(1.19-.46*tuck);
	}else if(detail==18){
		float front=smoothstep(.009,.08,p.z);
		float back=smoothstep(.009,.077,-p.z);
		float edge=1.-smoothstep(.001,.005,abs(x-.014));
		float row=1.-smoothstep(.0006,.0018,abs(x-.011));
		float thread=step(.44,fract(h*152.));
		float lapel=smoothstep(1.321,1.384,h-x*1.23);
		float crease=1.-smoothstep(.001,.004,abs(x-.091));
		result*=1.-front*(.42*edge-.15*row*thread*close)-.14*crease;
		result=mix(result,black,front*lapel);
		// Engraved plate above the right breast pocket.
		vec2 plate=vec2(p.x-.09,h-1.227);
		float frame=uniform_panel(plate,vec2(.041,.01))*front;
		float plaque=uniform_panel(plate,vec2(.039,.008))*front;
		float etch=block_letters(vec2(plate.x,-plate.y)/vec2(.061,.011)+.5);
		result=mix(result,gold,frame);
		result=mix(result,mix(black,ivory,.68*etch*close),plaque);
		metal=max(metal,.86*frame-.69*plaque);
		vec2 board=vec2(-p.x,1.248-h);
		float field=uniform_panel(board,vec2(.156,.052))*back;
		float border=uniform_panel(board,vec2(.159,.055))*back;
		vec2 screen=board/vec2(.272,.069)+.5;
		result=mix(result,navy*.55,border);
		result=mix(result,black,field);
		result=mix(result,ivory*.79,field*block_letters(screen)*smoothstep(.01,.26,close));
	}else if(detail==2 || detail==15){
		result=navy*1.18;
		if(detail==15)result*=.69+.26*smoothstep(1.308,1.399,h);
	}else if(detail==16 || detail==12){
		float pleat=1.-smoothstep(.001,.005,abs(abs(x-.089)-.012));
		float lip=1.-smoothstep(.001,.005,abs(h-1.163));
		result=detail==16?twill*(.85-.29*pleat):navy*(1.35-.28*lip);
	}else if(detail==14){
		result=gold*.69;
		metal=.81;
	}else if(detail==29){
		vec2 crest=vec2((p.x+.09)/.036,(h-1.25)/.041);
		float d=shield_edge(crest);
		float rim=1.-smoothstep(.026,.069,abs(d-.825));
		vec2 seal=crest*vec2(1.,1.11);
		float disc=1.-smoothstep(.597,.646,length(seal));
		float stripe=.5+.5*cos(crest.x*38.);
		result=mix(gold*.82,navy,rim);
		result*=.86+.14*stripe*close;
		result=mix(result,navy*.56,disc);
		result=mix(result,gold,badge_star(seal*1.76));
		metal=mix(.81,.48,disc);
	}else if(detail==30){
		float web=1.-smoothstep(.002,.005,abs(abs(h-.877)-.018));
		float belt=atan(p.x,p.z+.00001)*5.;
		float keeper=smoothstep(.89,.976,cos(belt));
		result=black*(1.+.72*keeper+.13*web);
	}else if(detail==32){
		float inside=uniform_panel(vec2(p.x,h-.876),vec2(.028,.016));
		float star=badge_star(vec2(p.x,h-.876)/.014);
		result=mix(gold*.69,black,inside);
		result=mix(result,gold,star);
		metal=.71;
	}else if(detail==31 || detail==33){
		float flap=1.-smoothstep(.001,.004,abs(h-.867));
		float snap=1.-smoothstep(.004,.006,length(vec2(x-.096,h-.879)));
		result=black*(1.31-.52*flap);
		if(detail==31){
			result=mix(result,ivory*.32,snap);
			metal=.82*snap;
		}else if(h>.888 && h<.94){
			float grill=uniform_panel(vec2(x-.096,h-.909),vec2(.021,.011));
			result*=1.16+.47*grill*cos(h*1028.)*close;
			float led=uniform_panel(vec2(x-.085,h-.932),vec2(.003,.002));
			result=mix(result,art_color(vec3(.47,.88,.35)),led);
		}
	}else if(detail==34){
		float edge=1.-smoothstep(.001,.003,abs(abs(p.z+.008)-.024));
		result=navy*(1.-edge*.34);
	}else result=base;
	return result*(.967+.31*fabric_noise);
}
