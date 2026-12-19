// Wrap aloha prints around the shirt and each sleeve independently.
// Using whole repeats at the back avoids stretching the motifs at the ribs.
vec3 resort_shirt(vec3 p,bool sleeve,float detail) {
	vec3 pearl=art_color(vec3(.964,.893,.75));
	vec3 coral=art_color(vec3(.91,.302,.169));
	vec3 ink=art_color(vec3(.092,.177,.23));
	float x=abs(p.x);
	float h=p.y;
	float a=sleeve?atan(p.z+.021,h-1.322):atan(p.x,p.z+.00001);
	float row=sleeve?1.53-x:h;
	vec2 uv=vec2(a*(sleeve?3.:7.)/TAU,row*7.4);
	uv.x+=.38*floor(uv.y);
	vec3 dye=jacket.rgb;
	if(outfit==1 || outfit==3){
		// A printed wave across the chest breaks into narrower stripes.
		float wave=row+.007*sin(a*(sleeve?3.:7.));
		float band=abs(wave-1.161);
		float edge=abs(abs(band-.073)-.012);
		float trim=1.-smoothstep(.002,.005,edge);
		float fill=1.-smoothstep(.046,.049,band);
		float ripple=.5+.5*cos(uv.y*14.+a*2.);
		dye=mix(dye,mix(pearl,coral,outfit==1?.21:.72),fill*(.681+.16*ripple));
		dye=mix(dye,pearl,trim*.78);
		if(outfit==3){
			float bar=abs(mod(row+.014,.036)-.018);
			float stripe=(1.-smoothstep(.003,.005,bar))*smoothstep(.09,.112,band);
			dye=mix(dye,pearl,stripe*.34);
		}
	}else{
		vec2 petal=fract(uv)-.5;
		float r=length(petal);
		float phase=floor(uv.y)*1.43+blink_phase;
		float angle=atan(petal.y,petal.x+.00001)+phase;
		float d=r-.187-.091*cos(5.*angle);
		float flower=1.-smoothstep(-.011,.011,d);
		float centre=1.-smoothstep(.03,.064,r);
		float pollen=smoothstep(.5,.96,cos(7.*angle));
		float leaf=1.-smoothstep(.071,.096,abs(petal.y-.58*petal.x)+.29*abs(abs(petal.x)-.28));
		float vein=1.-smoothstep(.005,.014,abs(petal.y-.58*petal.x));
		dye=mix(dye,ink,leaf*detail*(.56+.27*vein));
		vec3 pigment=outfit==0?pearl:mix(pearl,coral,.63);
		dye=mix(dye,pigment,flower*detail*(.83-.16*pollen));
		dye=mix(dye,outfit==0?coral:pearl,centre*detail);
	}
	if(sleeve){
		float cuff=1.-smoothstep(.002,.005,abs(x-.362));
		dye=mix(dye,pearl,cuff*.64);
	}else{
		float front=smoothstep(.038,.094,p.z);
		float lip=1.-smoothstep(.001,.004,abs(p.x-.014));
		float placket=1.-smoothstep(.012,.016,x);
		dye*=1.-.27*front*lip-.11*placket*front;
	}
	return dye;
}

vec3 board_shorts(vec3 p,float detail) {
	float h=p.y;
	float x=abs(p.x);
	float along=p.z-.004;
	vec3 sand=art_color(vec3(.736,.623,.469));
	vec3 ink=art_color(vec3(.124,.236,.319));
	vec3 dye=mix(ink,sand,step(.48,blink_phase));
	if(outfit==1)dye=mix(dye,art_color(vec3(.226,.38,.352)),.75);
	if(outfit==3)dye=mix(dye,art_color(vec3(.407,.271,.201)),.67);
	float side=smoothstep(.137,.166,x);
	float binding=(1.-smoothstep(.008,.013,abs(along)))*side;
	float mouth=1.-smoothstep(.002,.005,abs(h-.922+.907*x));
	float pocket=mouth*smoothstep(.045,.079,p.z)*smoothstep(.081,.111,x);
	float edge=stitch_line(h-.564,x+.49*p.z)+side*stitch_line(abs(along)-.015,h);
	dye*=1.-.33*binding-.49*pocket;
	dye*=.73+.27*smoothstep(.545,.575,h);
	return mix(dye,sand,min(.54,edge*.41*detail));
}
