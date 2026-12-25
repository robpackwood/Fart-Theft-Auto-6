// Pant, concentrate, grin and squeeze. A half-open jaw only moves
// the lower face. The startled blend still animates the whole head.
uniform vec4 effort;
uniform vec4 speech; // jaw, lip rounding, spread, brow
varying float jaw_open;

// A quick downstroke, a brief seal and a slower release. Use the
// simulation clock so the two lids agree even on a paused portrait.
float lid_stroke(float progress, float release) {
	return smoothstep(.0,.074,progress)*(1.-smoothstep(.099,release,progress));
}

vec3 act(int region, float dental_slot, vec3 p, vec3 blink_delta, vec3 grin_delta, vec3 alarm_delta, float time,
		inout vec3 position) {
	float tick = mod(time + phase*6.91,3.87+phase*1.54);
	// Offset residents' blinks and vary the interval from one cycle to
	// the next. The second stroke only follows an occasional full seal.
	float cycle_index=floor((time+phase*6.91)/(3.87+phase*1.54));
	float variation=sin(3.67*cycle_index+8.21*phase);
	float elapsed=tick-.82-.61*variation;
	float blink=lid_stroke(elapsed,.225+.041*phase);
	float second=.94*lid_stroke(elapsed-.31,.209)*smoothstep(.78,.97,variation);
	if(lead_id>0){
		float cycle=floor(time/4.23);
		variation=sin(2.63*cycle+phase*3.);
		float event_time=(lead_id==1?2.45:3.19)+.57*variation;
		elapsed=mod(time,4.23)-event_time;
		blink=lid_stroke(elapsed,.241+.025*variation);
		second=cycle>0. && variation<-.79 ? .91*lid_stroke(elapsed-.32,.206) : .0;
	}
	float work=effort.x;
	float focus=effort.y;
	float squeeze=max(reaction.y,effort.w);
	float alarm=reaction.x;
	float laughter=effort.z*(1.-squeeze);
	float side=smoothstep(-.019,.02,p.x);
	float half_smile=smile*(.76+.13*sin(time*1.35+phase*4.1)+.109*sin(time*2.09));
	half_smile*=1.-max(work*.75,focus);
	// Speech and a resting half-smile should not both pull the
	// corners up. Release a wide grin as the lips form a vowel.
	half_smile*=1.-.84*clamp(speech.x+speech.y,.0,1.);
	float grin=mix(half_smile,.76,laughter);
	float smiling=grin*(1.-max(alarm,squeeze))*(.84+side*.29);
	// Keep a quiet closed smile at rest. The leads' speech and laughter
	// use separate cues. Relax the lip corners while forming syllables.
	if(lead_id>0){
		float smile_peak=lead_id==1?.51:.657;
		// Let a smile arrive and settle, with quieter lips in concentration.
		float beat=.5+.5*sin(time*1.43+.39*sin(.94*time)+phase*TAU);
		half_smile=smile*(.57+.46*beat)*(1.-max(work*.75,focus));
		float articulation=clamp(speech.x+speech.y,0.,1.);
		smiling=mix(half_smile,smile_peak,laughter)*(1.-max(alarm,squeeze));
		smiling*=1.-.67*articulation;
	}
	float squint=.033+.022*phase+.034*smiling+.069*focus+.051*laughter;
	// At rest the upper lid covers the top of the iris. The outer cheek
	// pushes the lower lid up with a smile. Leave surprise and blinks free
	// to use the full range of the original expression targets.
	squint+=.018*smiling-(lead_id==0?.006:.027);
	// The relaxed upper lid meets the iris even before the cheek rises.
	if(lead_id>0){
		float follow=clamp(-attention.y*42.,-.049,.128);
		squint+=lead_id==1?.024+.109*smiling:.052+.046*smiling-.027*laughter;
		squint+=follow;
		squint+=.035*focus+.012*sin(.89*time+phase*3.);
	}
	if(lead_id==0){
		float gaze=clamp(-attention.y*34.,-.043,.091);
		squint+=.026+.028*smiling+gaze;
		if(long_style && !tied)squint+=.094;
	}else if(lead_id==1){
		// Allow the smile to raise the lower lid. Leave the outer
		// canthus in place on the blink key.
		squint+=.037+.016*smiling;
	}
	float close_lids = max(max(blink,second),max(squint,squeeze*.99))*(1.-.91*alarm);
	float breath=work*(.16+.047*sin(time*10.68));
	float laugh=laughter*(.418+.054*cos(time*18.67));
	if(lead_id==0)laugh*=.74*(1.-clamp(speech.x+speech.y,.0,1.));
	if(lead_id==1){
		// Let the centre part before the corners. Jaw movement is a
		// gradual response to laughter, independent of frame phase.
		float speak=smoothstep(.0,.095,dot(speech.xyz,speech.xyz));
		laugh=(.267+.013*cos(16.2*time))*smoothstep(.23,1.,laughter)*(1.-speak);
	}
	if(lead_id==2){
		// The resting lip seal stays closed. Release it gradually on a
		// laugh, yielding to speech before a consonant or rounded vowel.
		laugh=.249*smoothstep(.16,.96,laughter)*(1.-smoothstep(.0,.075,dot(speech.xyz,speech.xyz)));
	}
	float open=max(max(laugh,breath)*(1.-squeeze),speech.x*(1.-.42*alarm));
	// Distinguish a spoken vowel from surprise. Round vowels need less
	// vertical travel and the lower cheek follows the moving mandible.
	if(lead_id>0)open=max(max(laugh,breath)*(1.-squeeze),
		speech.x*((lead_id==2?.736:.82)+.09*speech.x-.16*speech.y)*(1.-.42*alarm));
	float opening=max(alarm,open);
	float lower=1.-smoothstep(.057,.09,p.y);
	position+=blink_delta*close_lids + grin_delta*smiling + alarm_delta*max(alarm,open*lower);
	// Rotate the upper lid back over the globe at rest. The lashes
	// follow the same curve, with no added lift on a closed eye.
	if(region==0 || region==4) {
		float inner=abs(abs(p.x)-iris_center);
		float lid=smoothstep(.109,.114,p.y)*(1.-smoothstep(.116,.124,p.y));
		lid*=smoothstep(.084,.102,p.z)*(1.-smoothstep(.007,.019,inner));
		float resting_lift=lead_id==1?.00163-.00014*side:.00093+.00107*nuance.w;
		if(lead_id==0){
			resting_lift=.00111+.00049*nuance.w;
			if(long_style && !tied)resting_lift=-.00026;
		}
		float lift=resting_lift*lid*(1.-close_lids)*(1.-alarm);
		lift*=lead_id==2?.892:1.19;
		if(lead_id>0){
			float outer=smoothstep(.029,.046,abs(p.x));
			float margin=smoothstep(.098,.106,p.y)*(1.-smoothstep(.107,.112,p.y));
			margin*=smoothstep(.077,.098,p.z)*(1.-smoothstep(.011,.021,inner));
			float warmth=smiling*(1.-.55*speech.y)*(lead_id==2?.6:1.)+.13*focus;
			position.y+=margin*(.00024+.00157*warmth)*(.71+.71*outer)*(1.-close_lids)*(1.-alarm);
			position.z+=margin*.00055*warmth*(1.-close_lids);
			lift*=lead_id==1?1.08:.87;
		}
		float pad=smoothstep(.097,.105,p.y)*(1.-smoothstep(.107,.111,p.y));
		pad*=smoothstep(.078,.096,p.z)*(1.-smoothstep(.008,.022,inner));
		position.y+=(.00018+.00054*smiling)*pad*(1.-close_lids)*(1.-alarm);
		position.y+=lift;
		position.z-=.12*lift;
		if(lead_id!=2){
			float rim=smoothstep(.099,.105,p.y)*(1.-smoothstep(.106,.110,p.y));
			rim*=smoothstep(.086,.103,p.z)*(1.-smoothstep(.002,.016,inner));
			position.y-=(lead_id==1?.00024:.00033+.00032*nuance.x)*rim*(1.-close_lids);
		}
	}
	if(region==5 && dental_slot>.5){
		// Rigid upper arch. The tongue and mandible pivot together,
		// driven by the lower jaw channel rather than the soft lip.
		position=p+alarm_delta*opening;
		return vec3(smiling,close_lids,opening);
	}
	if(region==5 && alarm_delta.y>-.005){
		position.y-=.0029*opening;
		position.z+=.0012*opening;
	} else if(region==5){
		position.y-=.0047*opening;
		position.z-=.0013*opening;
	} else if(region==1){
		position.z-=max(blink,squeeze)*.0024;
	} else if(region==0 || region==2 || region==7){
		vec2 f=vec2(abs(p.x),p.y);
		float face=smoothstep(.039,.086,p.z);
		float inner=1.-smoothstep(.01,.047,f.x);
		float brow=face*smoothstep(.116,.123,f.y)*(1.-smoothstep(.13,.15,f.y));
		float arch=sin(time*1.41+phase*5.3);
		float interest=smoothstep(.41,.98,arch)*(.37+.43*side);
		float lift=.00069*interest+.00152*laughter*(.54+side)+.00213*speech.w;
		lift+=.13*max(.0,attention.y)-.00043*blink;
		if(lead_id>0){
			float beat=smoothstep(.2,.97,arch);
			float tail=smoothstep(.021,.044,f.x);
			float accent=lead_id==1?side:1.-side;
			lift=.00081*beat*(.36+.64*accent)+.00132*laughter*(.43+tail);
			lift+=.00306*speech.w*(1.22-.5*tail)+.00084*smiling*tail;
			lift+=.17*max(.0,attention.y)-.00045*blink;
		}
		float knit=max(max(focus,.49*work),squeeze);
		position.y+=(lift-(.0003+.00375*inner)*knit)*brow;
		position.x-=sign(p.x)*.0014*inner*brow*knit;
		// Keep the slight one-sided pull for the residents.
		float line=1.-smoothstep(.002,.028,abs(f.x-.029));
		float dimple=face*line*(1.-smoothstep(.0,.043,abs(f.y-(lead_id==0?mouth_height:.045))));
		position.y+=.0022*dimple*smiling*(lead_id==0?.33+side:.26);
		position.z-=.0018*dimple*smiling;
		// A smile lifts the cheek pad as the outer corner moves up.
		// The fold settles back when the jaw starts forming a word.
		if(lead_id==0 && region==0){
			float grin_weight=smiling*(1.-speech.y);
			vec2 pad=(f-vec2(.041,.078))*vec2(54.,62.);
			float apple=face*exp(-dot(pad,pad))*grin_weight;
			position.y+=.00225*apple-.00118*dimple*speech.x;
			position.z+=.00176*apple;
			if(long_style && !tied){
				// The fitted smile is stronger than the generic crowd key.
				// Relax the corners and keep the centre of the mouth sealed.
				position.y-=dimple*(.00141+.00153*grin_weight);
				position.x-=sign(p.x)*dimple*(.00111+.00116*grin_weight);
			}
		}
		if(lead_id>0 && region==0) {
			float grin_weight=smiling*(1.-clamp(speech.x+speech.y,.0,1.))*(lead_id==2?.82:1.);
			vec2 q=(f-vec2(.042,.076))*vec2(48.,59.);
			float cheek=face*exp(-dot(q,q))*grin_weight;
			position.y+=.004*cheek+.001*dimple*grin_weight;
			position.y-=.00165*speech.x*dimple*(1.-alarm);
			position.x+=sign(p.x)*.00086*dimple*speech.z;
			position.y+=(side-.5)*.00082*smiling*dimple;
			// Follow the pull of the corners into the cheek. Let the two
			// sides settle at slightly different rates between words.
			float ease=1.-smoothstep(.01,.52,speech.x+speech.y);
			float curl=laughter*ease*(1.-alarm);
			vec2 edge=(f-vec2(.026,.048))*vec2(87.,69.);
			float corner=face*exp(-dot(edge,edge));
			float balance=side-.5;
			float rise_corner=(lead_id==2?.00192:.00118)+balance*.00067*sin(time*3.72);
			position.y+=corner*rise_corner*curl;
			position.x+=sign(p.x)*corner*curl*(lead_id==2?.00235:.00137);
			position.z-=corner*.00109*curl;
			if(lead_id==1){
				float tilt=face*exp(-pow(abs(f.y-.048)*73.,2.))*(1.-smoothstep(.027,.048,f.x));
				position.y-=balance*.00083*tilt*(.65+.35*ease);
			}
			position.z+=.0032*cheek;
			// Lift the corners with the cheek, leaving the centre of the
			// lips sealed. The speech envelope releases both together.
			if(lead_id==2){
				position.y+=.00112*grin_weight*dimple;
				position.z+=.00046*dimple*(1.-grin_weight);
			}
			vec2 pad=(f-vec2(.039,.092))*vec2(54.,101.);
			float rise=face*exp(-dot(pad,pad))*smiling;
			position.y+=.0021*rise;
			position.z+=.00096*rise;
			position.x+=sign(p.x)*dimple*grin_weight*.002;
		}
		float pout=face*(1.-smoothstep(.019,.042,f.x))*(1.-smoothstep(.009,.028,abs(f.y-(lead_id==0?mouth_height:.043))));
		position.x*=1.-.11*pout*squeeze;
		position.z+=.0032*pout*squeeze;
		position.y+=((lead_id==0?mouth_height:.042)-f.y)*.22*pout*squeeze;
		float contour=face*(1.-smoothstep(.023,.043,f.x))*(1.-smoothstep(.011,.037,abs(f.y-(lead_id==0?mouth_height:.04))));
		position.x*=1.+(.157*speech.z-.307*speech.y)*contour;
		position.z+=.0043*speech.y*contour;
		position.y+=speech.z*.0012*dimple;
	}
	return vec3(smiling,close_lids,opening);
}
