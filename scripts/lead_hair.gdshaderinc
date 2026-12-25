// Match the guide roots in docs/portraits/sweep.py. The close
// ribbons and the persistent comb share the same scalp transition.
float finger_hairline(vec3 p) {
	float x=abs(p.x);
	float brow=.188+.0027*sin(81.*p.x+.2)+.00065*cos(216.*p.x);
	brow+=.004*smoothstep(.017,.042,x)-.042*smoothstep(.036,.079,x);
	float nape=.047+.018*smoothstep(-.101,-.054,p.z);
	float ear=mix(nape,.122,smoothstep(-.061,.004,p.z));
	float burn=smoothstep(.015,.027,p.z)*(1.-smoothstep(.038,.048,p.z));
	ear-=(.028+.005*smoothstep(.025,.039,p.z))*burn;
	return p.y-mix(ear,brow,smoothstep(.037,.068,p.z));
}

// Signed distance to the row of short roots on the *fitted* forehead.
// Positive above the roots. The part is offset toward her right temple.
float brow_fringe(vec3 p){
	float d=abs(p.x-.006);
	float edge=.1695-8.1*d*d-.005*smoothstep(.034,.06,d);
	edge+=.0012*sin(182.*p.x-.4)+.00063*sin(407.*p.x);
	return p.y-edge;
}

void fit_lead_hair(vec3 bind, int region, vec2 uv, inout vec3 v, inout vec3 n) {
	vec3 p=bind;
	float x=abs(p.x);
	if(lead_id==1) {
		// The crest is modelled on the final skull. Let its internal
		// guides flatten under rain and pack beneath a hat with the scalp.
		if(region==9 || region==3) {
			float top=smoothstep(.14,.212,p.y);
			float tips=smoothstep(.0,.41,uv.y)*(1.-smoothstep(.67,1.,uv.y));
			v-=n*(.005*reaction.z*tips+float(cap)*.011*top);
		}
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
		// Comb the ends behind the shoulder in layers. Fan toward the
		// shoulder blade before the outer wisps peel off the solid cut.
		float curtain=(1.-smoothstep(-.064,.062,p.y))*edge*smoothstep(-.136,-.031,p.z);
		float lock_wave=sin(237.*p.x+91.*p.z+sin(43.*p.y));
		v.y-=curtain*(.012+.008*lock_wave);
		v.z-=curtain*(.035+.007*lock_wave);
		v.x+=sign(p.x)*curtain*.006*cos(39.*p.y+3.*p.z);
		v.z-=.024*tuck;
		v.x-=.006*sign(p.x)*edge*tuck;
		v.y+=back*smoothstep(.039,.218,-p.y)*(.009*sin(73.*p.x+.73)+.004*cos(121.*p.x)+.019);
		if(!cap) {
			float front=smoothstep(.043,.106,p.z);
			float fringe=front*smoothstep(.098,.159,p.y)*(1.-smoothstep(.187,.222,p.y));
			float left=1.-smoothstep(-.051,.02,p.x);
			float top=smoothstep(.137,.229,p.y);
			float split=1.-smoothstep(.002,.028,abs(p.x-.019-.09*p.z));
			float crown=top*(1.-smoothstep(.031,.102,-p.z));
			float ridge=sin(176.*p.z+88.*x+21.*p.y);
			// Let the weight of long hair pull it down behind the ear.
			// The tips curl softly behind the shoulder and keep their spring.
			float falloff=smoothstep(.031,.122,-p.y);
			float temple=smoothstep(.048,.123,x)*smoothstep(.028,.122,p.z);
			float ear=exp(-pow(abs(p.y-.089)*22.,2.)-pow(abs(p.z-.012)*21.,2.));
			float jaw=exp(-pow(abs(p.y-.062)*17.,2.))*smoothstep(-.028,.048,p.z);
			v.x+=sign(p.x)*edge*((-.005+.0013*ridge)*smoothstep(.015,.109,p.y)
				+.004*ear+.003*jaw);
			// Tuck the wider side behind the ear and let the free ends
			// spill toward the shoulder, keeping the fine strands together.
			float sidefall=smoothstep(.084,.132,x)*smoothstep(-.17,-.039,p.z);
			v.x-=sign(p.x)*(turn*(.004+.008*falloff)+sidefall*(.009+.004*jaw));
			v.z-=sidefall*(.007+.004*sign(p.x));
			v.z-=.002*temple+.004*turn;
			v.y-=.011*top+.027*falloff;
			v.z-=.009*edge*fall;
			v.x-=.014*fringe*(1.-smoothstep(.028,.072,x));
			v.y+=crown*(.001+.003*left-.004*split+.0009*ridge);
			v.y+=fringe*(.002-.012*left+.002*split);
			v.z+=.007*fringe+.002*crown;
			// Lift the meeting point of the two guides. Flatten the
			// sharp peak against a short band of fine roots at the part.
			float parting=exp(-pow(abs(p.x-.021-.048*p.z)*86.,2.));
			float roots=front*smoothstep(.131,.172,p.y)*(1.-smoothstep(.187,.211,p.y));
			float bend=.0021*sin(94.*p.x+43.*p.z)+.00071*sin(251.*p.x-122.*p.y);
			v.y+=roots*(.0036*parting+bend);
			v.z+=roots*(.00124*sin(136.*p.x+.97)-.0017*parting);
			if(region==8){
				// Lay the outer fan back onto the swept arc. The apex
				// of the guide is above the hairline and forward of the
				// crown. Work in bind coordinates so the cap still fits.
				vec3 q=(p-vec3(.052,.216,.083))/vec3(.045,.043,.044);
				float flyaway=exp(-dot(q,q))*(.91+.09*sin(139.*p.x));
				v-=vec3(.0084,.022,.021)*flyaway;
				// Follow the bend of the temple instead of crossing
				// the brow and the top of the aviator in a straight line.
				vec3 fringe_dist=(p-vec3(.051,.156,.104))/vec3(.036,.034,.023);
				float comb=exp(-dot(fringe_dist,fringe_dist));
				v+=comb*vec3(.010,.007,-.009);
				float temple_tip=smoothstep(.048,.071,x)*smoothstep(.043,.091,p.z)
					*(1.-smoothstep(.098,.141,p.y));
				v.z-=temple_tip*.009;
				float arc=sin(PI*uv.y);
				v.z+=.0035*roots*arc;
				v.x+=.0026*fringe*arc*sin(186.*p.y);
			}
			if(region==8)v+=n*(.0018*sin(PI*uv.y)*(1.-reaction.z)*smoothstep(.039,.179,p.y));
		}
		n=normalize(n+vec3(.12*turn*sign(p.x)*curl,-.19*turn*cos(wave),.075*back*curl));
	}
}

// Cool the deep brown at the roots. Let the warm accents follow the same
// curves on the distant shell and on the close, individually drawn fibres.
vec3 lead_hair_tone(vec3 p, float strand) {
	if(part!=0 && part!=3 && part!=6 && part!=8 && part!=9)return dye.rgb;
	vec3 deep=mix(art_color(vec3(.094,.072,.083)),dye.rgb,.33);
	if(lead_id==1){
		float crest=smoothstep(.137,.195,p.y)*smoothstep(-.027,.047,p.z);
		float u=p.x+.48*p.z-.33*p.y;
		float locks=.5+.5*sin(321.*u+1.1*sin(113.*u)+.74*cos(182.*u));
		// Follow the actual fibres in the short cut. Irregular silver
		// tips at the temples warm into brown near the crown.
		float fine=part==0?smoothstep(.29,.77,strand):strand;
		locks=mix(.18+.54*fine,locks,crest);
		float temples=smoothstep(.053,.076,abs(p.x))*(1.-smoothstep(.139,.202,p.y));
		float seam=1.-smoothstep(.0,.004,abs(divide(p)));
		// The crest has its own comb coordinates. Keep the lowlights
		// continuous from root to tip as the locks turn over the forehead.
		if(part==3 || part==9)locks=mix(locks,strand,.81*crest);
		vec3 tone=mix(deep*.73,art_color(vec3(.405,.283,.216)),.029+.241*locks*locks);
		tone=mix(tone,art_color(vec3(.64,.619,.593)),silver*temples*(.075+.69*locks*locks));
		return tone*(1.-.32*seam*smoothstep(.171,.208,p.y));
	}
	float back=smoothstep(.036,.126,-p.z);
	float u=mix(p.z+.42*abs(p.x)+.19*p.y,p.x,back);
	u+=.006*sin(33.*p.y+46.*u)+.002*sin(84.*p.y+62.*u);
	float highlight=.5+.5*sin(217.*u+.84*cos(76.*u)+1.2*sin(48.*u));
	float shine=smoothstep(.56,1.,highlight)*(.46+.34*sin(416.*u+27.*p.y));
	float ends=1.-smoothstep(-.22,.14,p.y);
	// Keep the roots near black with cool chocolate undertones. A few
	// chestnut strands catch the light where each wave turns outward.
	float strand_tone=(part==8 || part==3)?strand:.48;
	float chestnut=(.046+.089*ends+.22*shine)*(.61+.67*strand_tone);
	return mix(deep*.72,art_color(vec3(.334,.219,.173)),chestnut);
}
