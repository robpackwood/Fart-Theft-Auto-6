// Pant, concentrate, grin and squeeze. A half-open jaw only moves
// the lower face. The startled blend still animates the whole head.
uniform vec4 effort;
uniform vec4 speech; // jaw, lip rounding, spread, brow
varying float jaw_open;

vec3 act(int region, float dental_slot, vec3 p, vec3 blink_delta, vec3 grin_delta, vec3 alarm_delta, float time,
		inout vec3 position) {
	float tick = mod(time + phase*6.91,3.87+phase*1.54);
	float blink = 1.0-smoothstep(0.014,0.119,abs(tick-0.125));
	float second = (1.0-smoothstep(0.012,0.11,abs(tick-0.44)))*smoothstep(0.5,0.79,phase);
	float work=effort.x;
	float focus=effort.y;
	float squeeze=max(reaction.y,effort.w);
	float alarm=reaction.x;
	float laughter=effort.z*(1.-squeeze);
	float side=smoothstep(-.019,.02,p.x);
	float half_smile=smile*(.76+.13*sin(time*1.35+phase*4.1)+.109*sin(time*2.09));
	half_smile*=1.-max(work*.75,focus);
	float grin=mix(half_smile,1.13,laughter);
	float smiling=grin*(1.-max(alarm,squeeze))*(.84+side*.29);
	// Keep both creases in sync. The relaxed expression comes from the
	// cheek pads and a small lip curl, without pulling up a single corner.
	if(lead_id==1)smiling=mix(half_smile,.69,laughter)*(1.-max(alarm,squeeze));
	if(lead_id==2)smiling=grin*(1.-max(alarm,squeeze))*(.955+side*.09);
	float squint=.033+.022*phase+.034*smiling+.069*focus+.051*laughter;
	float close_lids = max(max(blink,second),max(squint,squeeze*.99))*(1.-.91*alarm);
	float breath=work*(.16+.047*sin(time*10.68));
	float laugh=laughter*(.418+.054*cos(time*18.67));
	if(lead_id==1)laugh*=smoothstep(.19,.91,laughter)*.745;
	if(lead_id==2){
		// Her broad smile parts the lips at the same time as the cheeks
		// rise. Give speech, a blink of strain or a frown precedence.
		float resting=smoothstep(.33,.755,half_smile)*.308;
		float show=max(resting,laughter*.261+.136*smoothstep(.03,.38,laughter));
		laugh=max(laugh,show*(1.-smoothstep(.0,.1,dot(speech.xyz,speech.xyz))));
	}
	float open=max(max(laugh,breath)*(1.-squeeze),speech.x*(1.-.42*alarm));
	float opening=max(alarm,open);
	float lower=1.-smoothstep(.057,.09,p.y);
	position+=blink_delta*close_lids + grin_delta*smiling + alarm_delta*max(alarm,open*lower);
	// Rotate the upper lid back over the globe at rest. The lashes
	// follow the same curve, with no added lift on a closed eye.
	if(region==0 || region==4) {
		float inner=abs(abs(p.x)-iris_center);
		float lid=smoothstep(.109,.114,p.y)*(1.-smoothstep(.116,.124,p.y));
		lid*=smoothstep(.084,.102,p.z)*(1.-smoothstep(.007,.019,inner));
		float lift=(lead_id==1?.00068+.00054*side:.00093+.00107*nuance.w)*lid*(1.-close_lids)*(1.-alarm);
		position.y+=lift;
		position.z-=.12*lift;
		if(lead_id!=2){
			float rim=smoothstep(.099,.105,p.y)*(1.-smoothstep(.106,.110,p.y));
			rim*=smoothstep(.086,.103,p.z)*(1.-smoothstep(.002,.016,inner));
			position.y-=(lead_id==1?.00055:.00033+.00032*nuance.x)*rim*(1.-close_lids);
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
		float lift=.0014*max(0.,arch)*side+.0021*laughter*(.5+side)+.0026*speech.w;
		float knit=max(max(focus,.49*work),squeeze);
		position.y+=(lift-(.0003+.00375*inner)*knit)*brow;
		position.x-=sign(p.x)*.0014*inner*brow*knit;
		// Pull just one corner up. The cheek follows toward the eye.
		float line=1.-smoothstep(.002,.028,abs(f.x-.029));
		float dimple=face*line*(1.-smoothstep(.0,.043,abs(f.y-(lead_id==0?mouth_height:.045))));
		position.y+=.0022*dimple*smiling*(lead_id==1?.41:.33+side);
		position.z-=.0018*dimple*smiling;
		// A smile lifts the cheek pad as the outer corner moves up.
		// The fold settles back when the jaw starts forming a word.
		if(lead_id>0 && region==0) {
			float grin_weight=smiling*(1.-clamp(speech.x+speech.y,.0,1.));
			vec2 q=(f-vec2(.042,.076))*vec2(48.,59.);
			float cheek=face*exp(-dot(q,q))*grin_weight;
			position.y+=.004*cheek+.0021*dimple*grin_weight;
			position.z+=.0028*cheek;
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
