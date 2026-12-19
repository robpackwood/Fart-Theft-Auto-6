// The short cut is painted on the scalp with a second mesh of fine locks
// (part 9). Both surfaces use the same part and hairline in bind space.
float finger_hairline(vec3 p) {
	float x=abs(p.x);
	float brow=.189+.002*sin(92.*p.x+.4)+.0009*cos(275.*p.x);
	brow+=.0035*smoothstep(.019,.046,x)-.038*smoothstep(.034,.081,x);
	float nape=.047+.018*smoothstep(-.101,-.054,p.z);
	float ear=mix(nape,.118,smoothstep(-.061,.004,p.z));
	float burn=smoothstep(.015,.027,p.z)*(1.-smoothstep(.038,.048,p.z));
	ear-=(.028+.005*smoothstep(.025,.039,p.z))*burn;
	return p.y-mix(ear,brow,smoothstep(.038,.067,p.z));
}

void fit_lead_hair(vec3 bind, int region, vec2 uv, inout vec3 v, inout vec3 n) {
	vec3 p=bind;
	float x=abs(p.x);
	if(lead_id==1) {
		if(cap || (region!=0 && region!=9) || p.y<.113)return;
		if(region==9){
			// Slide the roots down the curved forehead to the new brow.
			// Zero at the temples and at the crown of the original cut.
			float delta=.013*(1.-smoothstep(.017,.046,x))*smoothstep(.046,.086,p.z);
			delta*=1.-smoothstep(.198,.225,p.y);
			vec3 slide=delta*vec3(.08,-1.,.78+smoothstep(.202,.223,p.y)*.27);
			p+=slide;
			v+=slide;
		}
		// The small section rolls back above the ear. On the long side
		// the locks turn up at their roots and over onto a broad crest.
		float d=divide(p);
		float split=1.-smoothstep(.001,.012,abs(d));
		float broad=smoothstep(-.022,.019,d)*(1.-smoothstep(.036,.077,p.x));
		float front=smoothstep(.009,.077,p.z);
		float cut=finger_hairline(p);
		float above=smoothstep(-.006,.017,cut);
		float crown=smoothstep(.155,.217,p.y);
		float quiff=crown*front*broad*above;
		float side=smoothstep(.035,.075,x)*smoothstep(.113,.184,p.y)*above;
		float dry=1.-.28*reaction.z;
		float groove=split*smoothstep(.162,.212,p.y)*smoothstep(-.053,.035,p.z);
		float root=front*(1.-smoothstep(.0,.028,abs(cut-.002)));
		float fold=318.*(p.x+.59*p.z-.57*p.y)+.84*sin(113.*p.x+43.*p.z);
		float tuft=sin(fold)+.45*sin(1.87*fold);
		float flank=smoothstep(.008,.042,x);
		v.y+=dry*((.005+.007*flank)*quiff+.005*side-.002*groove+.0009*tuft*quiff)-.003*root-.003*crown;
		v.z+=dry*(.014*quiff+.004*front*side-.002*groove+.0008*tuft*quiff);
		v.x+=dry*(.005*quiff+.005*sign(p.x)*side-.001*groove);
		if(region==9)v+=n*(.0027*quiff*sin(PI*uv.y)*dry);
		// Turn the surface under the forelock, then back toward the
		// light over the top. Part and clump ridges interrupt the sheen.
		float slope=.19*cos(fold)*quiff+.18*sign(d)*groove;
		n=normalize(n+dry*vec3(-slope,.20*quiff-.29*root,.15*quiff));
	} else if(region==3 || region==8 || region==6) {
		// Layer the outer fall over the shorter pieces around the face.
		// Anchor the roots and keep the ends above the back print.
		float edge=smoothstep(.044,.098,x);
		float fall=1.-smoothstep(.055,.162,p.y);
		float back=smoothstep(.066,.15,-p.z);
		float wave=31.*p.y+10.*p.z+.74*sign(p.x);
		float curl=sin(wave)+.27*sin(1.72*wave+42.*p.z);
		float turn=fall*edge;
		v.x+=sign(p.x)*turn*(.005+.006*curl+.008*smoothstep(.04,.134,-p.y));
		v.z+=turn*(.006*cos(wave)+.002*sin(55.*p.y-29.*p.z));
		// Draw the underside behind the shoulders as it passes the chin.
		float tuck=(1.-smoothstep(-.068,.049,p.y))*smoothstep(-.142,-.043,p.z);
		v.z-=.024*tuck;
		v.x-=.006*sign(p.x)*edge*tuck;
		v.y+=back*smoothstep(.039,.154,-p.y)*(.009*sin(73.*p.x+.73)+.004*cos(121.*p.x)+.003);
		if(!cap) {
			float front=smoothstep(.043,.106,p.z);
			float fringe=front*smoothstep(.098,.159,p.y)*(1.-smoothstep(.187,.222,p.y));
			float left=1.-smoothstep(-.051,.02,p.x);
			float top=smoothstep(.137,.229,p.y);
			float split=1.-smoothstep(.002,.028,abs(p.x-.019-.09*p.z));
			float crown=top*(1.-smoothstep(.031,.102,-p.z));
			float ridge=sin(176.*p.z+88.*x+21.*p.y);
			v.x+=sign(p.x)*edge*(.007+.0018*ridge)*smoothstep(.015,.109,p.y);
			v.x-=.010*fringe*(1.-smoothstep(.028,.072,x));
			v.y+=crown*(.004+.005*left-.007*split+.0013*ridge);
			v.y+=fringe*(.001-.014*left+.003*split);
			v.z+=.007*fringe+.002*crown;
			if(region==8)v+=n*(.0018*sin(PI*uv.y)*(1.-reaction.z)*smoothstep(.039,.179,p.y));
		}
		n=normalize(n+vec3(.12*turn*sign(p.x)*curl,-.19*turn*cos(wave),.075*back*curl));
	}
}

// Cool the deep brown at the roots. Let the warm accents follow the same
// curves on the distant shell and on the close, individually drawn fibres.
vec3 lead_hair_tone(vec3 p) {
	if(part!=0 && part!=3 && part!=6 && part!=8 && part!=9)return dye.rgb;
	vec3 deep=mix(art_color(vec3(.094,.072,.083)),dye.rgb,.33);
	if(lead_id==1){
		float crest=smoothstep(.137,.195,p.y)*smoothstep(-.027,.047,p.z);
		float u=p.x+.48*p.z-.33*p.y;
		float locks=.5+.5*sin(321.*u+1.1*sin(113.*u)+.74*cos(182.*u));
		float arc=atan(p.x,p.z+.00001)*26.-41.*p.y;
		locks=mix(.46+.44*sin(arc+.76*sin(.46*arc)),locks,crest);
		float temples=smoothstep(.053,.076,abs(p.x))*(1.-smoothstep(.139,.202,p.y));
		float seam=1.-smoothstep(.0,.006,abs(divide(p)));
		vec3 tone=mix(deep,art_color(vec3(.354,.228,.156)),.41*locks*locks);
		tone=mix(tone,art_color(vec3(.64,.619,.593)),silver*temples*(.24+.76*locks));
		return tone*(1.-.32*seam*smoothstep(.171,.208,p.y));
	}
	float back=smoothstep(.036,.126,-p.z);
	float u=mix(p.z+.42*abs(p.x)+.19*p.y,p.x,back);
	u+=.006*sin(33.*p.y+46.*u)+.002*sin(84.*p.y+62.*u);
	float highlight=.5+.5*sin(217.*u+.84*cos(76.*u)+1.2*sin(48.*u));
	float shine=smoothstep(.56,1.,highlight)*(.46+.34*sin(416.*u+27.*p.y));
	return mix(deep,art_color(vec3(.354,.207,.138)),shine);
}
