// Hat coordinates are local to the portrait. Both stitch paths and
// stamped insignia rotate with the brim through the full toss.
const int CROWN=13;
const int BAND=14;
const int VISOR=15;
const int EMBLEM=16;
const int BUTTON=17;
const int BRAID=18;
const int STRAP=19;
const int RIDGE=20;
const int TUFT=21;
const int LINING=22;

// Two letters stitched into the cloth patches.
float city_letters(vec2 p){
	vec2 cell=vec2(abs(p.x)-.56,p.y);
	float arc=1.-smoothstep(.115,.185,abs(length(cell*vec2(1.14,.9))-.46));
	float notch=smoothstep(.086,.164,cell.x*sign(p.x))*(1.-smoothstep(.13,.226,abs(p.y)));
	float crossbar=uniform_panel((p-vec2(-.39,-.066))*.022,vec2(.0051,.0026));
	float foot=uniform_panel((p-vec2(-.239,-.226))*.022,vec2(.0029,.0035));
	return max(max(crossbar,foot),arc*(1.-notch));
}

vec3 headwear(vec3 p,vec3 point,vec2 path,int part,inout vec3 normal,out vec2 finish){
	float h=p.y;
	float x=abs(p.x);
	float measure=max(length(dFdx(p)),length(dFdy(p)));
	float close=1.-smoothstep(.002,.008,measure);
	float arc=atan(p.x,p.z+.00001);
	float around=arc*.144;
	float grain=texture(weave,vec2(p.x+.53*p.z,h-.32*p.z)*5.).r-.5;
	float yarn=sin(h*895.+around*606.);
	float rough=.83;
	float relief=.0;
	float metal=.0;
	vec3 cream=art_color(vec3(.973,.921,.804));
	vec3 navy=art_color(vec3(.081,.115,.178));
	vec3 black=art_color(vec3(.044,.054,.068));
	vec3 gold=art_color(vec3(.967,.737,.339));
	vec3 paint=jacket.rgb;
	if(air_uniform){
		paint=mix(navy,jacket.rgb,.23)*(.91+.22*grain+.047*close*yarn);
		rough=.82;
		if(part==BAND){
			float rim=abs(h-.208-.013*cos(arc))-.018;
			paint=black*(1.32+.42*smoothstep(-.003,.002,rim));
			rough=.48;
		}else if(part==VISOR){
			float edge=1.-smoothstep(.008,.036,abs(path.y-.903));
			paint=black*(1.28-.62*edge*close+.27*smoothstep(.948,1.,path.y));
			rough=.244;
			relief=-edge*.00051*close;
		}else if(part==BUTTON || part==BRAID){
			float twist=.5+.5*cos(around*732.+h*696.);
			paint=gold*(part==BUTTON?.82:.87-.37*twist*close);
			rough=.33;
			metal=.64;
			relief=part==BRAID?.00062*twist*close:.0;
		}else if(part==EMBLEM){
			vec2 crest=vec2(p.x/.038,(h-.282)/.042);
			float rim=1.-smoothstep(.029,.086,abs(shield_edge(crest)-.78));
			float disc=1.-smoothstep(.606,.66,length(crest));
			float star=badge_star(crest*1.73);
			paint=gold*(.933+.118*close*cos(crest.x*42.));
			paint=mix(paint,navy,max(rim,disc));
			paint=mix(paint,gold,star);
			rough=.34;
			metal=.68-.52*disc+.49*star;
			relief=.0017*star-.00078*rim;
		}
	}else if(wardrobe==6){
		// Ridged polypropylene hardhat with a rubber harness and
		// reflective patches. These sit above the roll of the shell.
		float band=h-.23-.008*cos(arc);
		float marking=(1.-smoothstep(.011,.015,abs(band)))*smoothstep(.57,.75,abs(arc));
		float gap=1.-smoothstep(.01,.024,abs(abs(arc)-1.62));
		vec3 shell=outfit==1?art_color(vec3(.89,.851,.759)):art_color(vec3(.978,.635,.068));
		paint=mix(shell,cream,marking*(1.-gap)*.88);
		if(part==VISOR)paint=shell*.86;
		if(part==RIDGE)paint=shell*1.02;
		if(part==LINING || part==BUTTON)paint=black;
		if(part==CROWN && p.z>.086){
			vec2 patch=vec2(p.x,h-.251);
			float box=uniform_panel(patch,vec2(.043,.028));
			paint=mix(paint,navy,box);
			paint=mix(paint,cream,city_letters(patch/.029)*box);
		}
		rough=.429;
		paint*=.94+grain*.23;
	}else if(wardrobe==4){
		// Separate folded cuff in a tighter gauge than the crown.
		float pitch=part==BAND?131.:86.;
		float run=arc*pitch;
		float cell=abs(fract(run/TAU)-.5);
		float cable=sin(run*2.)*.5+.5;
		float thread=.5+.5*sin(h*1317.+cell*4.6);
		float rib=.5+.5*cos(run);
		float weave_mask=close*(1.-smoothstep(.57,2.66,fwidth(run)));
		if(part==TUFT){
			paint=mix(cream,jacket.rgb,.47)*(.86+.79*grain);
			relief=grain*.0018*close;
		}else if(part==EMBLEM){
			float theta=atan(p.x/.14,(p.z-.003)/.179);
			vec2 badge=vec2((theta+.564)*.158,h-.205-.012*cos(theta));
			float inset=uniform_panel(badge,vec2(.026,.013));
			paint=mix(art_color(vec3(.342,.213,.127)),art_color(vec3(.662,.433,.254)),inset);
			float peaks=min(abs(badge.x-.007)*1.25+badge.y-.004,abs(badge.x+.006)*1.11+badge.y-.009);
			float mountains=(1.-smoothstep(-.001,.001,peaks))*smoothstep(-.009,-.007,badge.y);
			float sun=1.-smoothstep(.002,.004,length(badge-vec2(.014,.007)));
			paint=mix(paint,navy,max(mountains,sun)*inset);
			rough=.629;
		}else{
			float knit=(.266*rib+.11*thread+.034*cable-.205)*weave_mask;
			paint*=part==BAND?.686:.843;
			paint*=1.+knit+.34*grain;
			relief=knit*.00179;
		}
	}else{
		// Cotton twill, panel seams, ventilation holes and bill stitching.
		bool contrast=outfit==2 || blink_phase>.681;
		vec3 under=contrast?navy:jacket.rgb*.68;
		vec3 cotton=contrast?mix(cream,jacket.rgb,.27):jacket.rgb;
		paint=cotton;
		if(part==CROWN){
			float seam=abs(fract(arc*3./PI)-.5);
			float joint=1.-smoothstep(.002,.029,seam);
			float stitches=1.-smoothstep(.002,.009,abs(seam-.036));
			float thread=smoothstep(.37,.66,fract(h*162.));
			float seat=1.-smoothstep(.003,.007,abs(h-.194-.011*cos(arc)));
			vec2 vent=vec2(.14*(mod(arc+PI/6.,PI/3.)-PI/6.),h-.276);
			float eye=length(vent);
			float rim=1.-smoothstep(.001,.003,abs(eye-.006));
			float hole=1.-smoothstep(.002,.005,eye);
			paint*=1.-seat*.23-joint*.38+close*(.24*stitches*thread+.26*rim-.68*hole);
			relief=close*(.0007*rim-.0012*joint-.0014*hole);
		}else if(part==VISOR){
			float row=fract(path.y*20.);
			float line=1.-smoothstep(.026,.19,abs(row-.5));
			float thread=step(.39,fract(path.x*34.));
			float trim=line*close*smoothstep(.65,.77,path.y);
			paint=under*(.82+.17*trim*thread);
			relief=trim*.00049;
			rough=.717;
		}else if(part==EMBLEM){
			vec2 crest=vec2(p.x/.04,(h-.255)/.034);
			float shape=length(crest);
			float border=1.-smoothstep(.017,.063,abs(shape-.822));
			float logo=city_letters(crest*vec2(1.36,1.22));
			if(outfit==2)logo=badge_star(crest*1.5);
			if(outfit==3){
				float chevron=abs(mod(crest.y+.47*abs(crest.x)+.16,.328)-.164);
				logo=(1.-smoothstep(.048,.088,chevron))*(1.-smoothstep(.603,.66,shape));
			}
			paint=mix(navy,cream,max(logo,border));
			relief=logo*.0012;
		}else if(part==STRAP)paint=under;
		else if(part==BUTTON){
			paint=h>.25?under:gold*.64;
			metal=h>.25?.0:.76;
			rough=h>.25?.81:.37;
		}
		paint*=.975+.19*grain+.038*close*yarn;
	}
	normal=fabric_relief(point,normal,relief);
	finish=vec2(max(.17,rough-.228*wetness),metal);
	return paint*(1.-wetness*(metal>.2?.09:.273));
}
