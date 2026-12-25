// Work in head-local metres. Bind-space weights keep the sculpt attached
// to the same landmarks when the expression, camera or mesh LOD changes.
float oval(vec2 p, vec2 centre, vec2 radius) {
	vec2 delta=(p-centre)/radius;
	return exp(-dot(delta,delta));
}

// Shape the soft tissue on the live mesh, after the performance and
// individual bone proportions. All offsets are in head-local metres.
// Keep the margins of the eye, the teeth and the collar on their anchors.
void facial_planes(vec3 p, int region, float grin, inout vec3 v, inout vec3 n) {
	float side=sign(p.x);
	vec2 f=vec2(abs(p.x),p.y);
	float mask=smoothstep(.026,.084,p.z);
	float female=lead_id==2?1.:0.;

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	if(region==0 || region==7){
		float jaw=oval(f,vec2(.057,.031),vec2(.026,.034))*smoothstep(-.004,.038,p.z);
		float chin=oval(f,vec2(.0,.013),vec2(.026,.012))*mask;
		float breadth=lead_id==1?-.00094:(lead_id==2?.0:.0026*nuance.x);
		v.x+=side*jaw*breadth;
		v.y-=chin*(lead_id==1?.0005:(lead_id==2?.0:.0012));
		v.z+=chin*((lead_id==2?.0:.0004)+.0009*nuance.y);
		float mandible=oval(f,vec2(.033,.018),vec2(.023,.016))*mask;
		v.x+=side*mandible*(lead_id==1?.0003:.0009);
		v.y+=mandible*(lead_id==1?.001:.0001);
		// The arch turns into the temple before the ear. Keep the high
		// point of the cheek inside that arc when the smile lifts it.
		float arch=oval(f,vec2(.062,.081),vec2(.019,.025))*mask;
		v.x-=side*arch*(lead_id==1?.0008:(lead_id==2?.00052:.0016));
		float cheek=oval(f,vec2(.043,.081),vec2(.021,.016))*mask;
		float hollow=oval(f,vec2(.052,.052),vec2(.017,.018))*mask;
		float expression_gain=clamp(grin*(1.-speech.y),0.,1.);
		float fold_x=.016+(.067-p.y)*.55;
		float fold=oval(f,vec2(fold_x,.057),vec2(.004,.013))*mask;
		float bridge=oval(f,vec2(.0,.091),vec2(.008,.021))*mask;
		// The Blender sculpt already carries the cheek and bridge planes.
		// Only add the expressive component of the cheek lift here.
		if(lead_id==2){
			cheek*=.18;
			hollow*=.09;
			bridge*=.11;
			fold*=.34;
		}
		float slope=(.024+.039*expression_gain)*fold;
		v.z+=cheek*(.0008+.0012*expression_gain)-.0012*hollow-.00046*fold*expression_gain+.0014*bridge;
		v.y+=cheek*(.001+.0011*expression_gain);
		n=normalize(n+vec3(side*(.19*cheek*(f.x-.043)/.021-.16*hollow*(f.x-.052)/.017
			-slope*(f.x-fold_x)/.004+.22*bridge*f.x/.008),
			.19*cheek*(f.y-.081)/.016-.16*hollow*(f.y-.052)/.018-.12*chin,0.));
	}
#endif
	// Match the orbit on Forward+ and Compatibility.
	// Keep lashes attached and the eyes deep in their sockets. The brow,
	// lid, sclera and iris have to move together to avoid exposed seams.
	if(region==0 || region==1 || region==2 || region==4){
		float orbit=mask*oval(f,vec2(iris_center,.112),vec2(.027,.015));
		v.z-=orbit*(.0011-.00043*female);
		// Narrow the opening at the corners, keeping the iris and lash
		// attachments together as the outer canthus lifts slightly.
		float span=(f.x-iris_center)*orbit;
		v.x+=side*(lead_id>0?.031:.012)*span;
		v.y+=span*(.066+.019*side+.022*nuance.y);
		float brow=mask*oval(f,vec2(iris_center,.129),vec2(.024,.009));
		v.z+=brow*(.0021+.0007*age);
		v.y-=brow*(.0005+.0004*female);
	}
}

void fit_finger(vec3 p, int region, vec2 pose, inout vec3 v, inout vec3 normal) {
	float x=abs(p.x);
	float front=smoothstep(.038,.085,p.z);
	vec2 f=vec2(x,p.y);
	if(region==0){
		// Flare the base of the neck into the trapezius. Leave the last
		// ring tucked inside the shirt during a turn or an upward nod.
		float neck=(1.-smoothstep(-.017,.026,p.y))*(1.-smoothstep(.021,.065,p.z));
		float flare=smoothstep(-.078,-.048,p.y)*(1.-smoothstep(-.042,-.003,p.y));
		v.x*=1.+neck*(.041+.213*flare);
		v.z+=(.0028+.004*flare)*neck*smoothstep(-.017,.027,p.z);
		normal=normalize(normal+vec3(.0,.23*neck*flare,.0));
	}
	if(region==0 || region==7){
		// Define the jaw plane above the throat and bring the chin forward
		// independently of the lower lip. Leave the collar ring fixed.
		float under=oval(p.zy,vec2(.064,-.018),vec2(.034,.026));
		float chin=front*oval(f,vec2(.0,.012),vec2(.034,.016));
		float angle=smoothstep(.015,.047,x)*smoothstep(.004,.044,p.z)
			*oval(f,vec2(.05,.022),vec2(.037,.026));
		// The sculpt already defines the jaw width. Turn the underside
		// up toward the ear without inflating the cheek during a smile.
		float jaw_edge=smoothstep(.022,.055,x)*(1.-smoothstep(.002,.045,p.y))*smoothstep(.008,.072,p.z);
		float pad=oval(f,vec2(.009,.009),vec2(.034,.017))*front;
		// Soften the transition from chin to jaw. Shape both sides with
		// a continuous slope across the centre to avoid a hard highlight.
		float taper=front*oval(f,vec2(.032,.011),vec2(.023,.023));
		v.y+=.0024*under+.0011*chin+.002*jaw_edge+.0022*taper;
		v.z+=.00062*pad+.00035*chin-.0012*taper;
		v.x-=smoothstep(.0,.024,x)*sign(p.x)*(.0012*angle+.00135*taper);
		normal=normalize(normal+vec3(.085*p.x/.025*chin+sign(p.x)*.077*jaw_edge,
			.135*chin*(p.y-.012)/.016-.09*under-.07*jaw_edge,0.));

		// Raised cheekbone and a shallow groove from the nose to the
		// corner of the mouth. Release the smile for rounded syllables.
		float smile_weight=smoothstep(.09,.64,pose.x)*(1.-speech.y);
		float cheek=front*oval(f,vec2(.044,.082),vec2(.022,.017));
		float hollow=front*oval(f,vec2(.051,.054),vec2(.019,.021));
		float fold_x=.032-.47*(p.y-.049)-7.*(p.y-.049)*(p.y-.049);
		float fold=front*oval(f,vec2(fold_x,.056),vec2(.0048,.017));
		v.z+=.0009*cheek-.001*hollow-.00135*smile_weight*fold;
		v.y+=.0014*smile_weight*cheek;
		v.x-=sign(p.x)*.0015*hollow;
		normal=normalize(normal+vec3(sign(p.x)*(.071*cheek*(x-.044)/.022
			-.067*hollow*(x-.051)/.019-.135*fold*(x-fold_x)/.0048*smile_weight),.091*cheek*(p.y-.082)/.017,0.));

		// Round off the tip and shape the wings of the nose.
		float nose=oval(f,vec2(.0,.072),vec2(.017,.013))*smoothstep(.107,.124,p.z);
		v.z+=.0013*nose;
		float bulb=oval(f,vec2(.0,.073),vec2(.011,.009))*smoothstep(.111,.127,p.z);
		float wing=oval(f,vec2(.012,.068),vec2(.0057,.0067))*front;
		v.y-=.00023*nose+.00068*bulb+.00172*wing;
		v.z+=.00144*bulb-.00042*wing;
		v.x+=sign(p.x)*.00072*wing;
		normal=normalize(normal+vec3(sign(p.x)*(.26*bulb*x/.011+.21*wing*(x-.012)/.0057),
			.24*bulb*(p.y-.073)/.009+.19*wing*(p.y-.068)/.0067,.0));
		v.x*=1.-.017*nose;
	}
	if(region==0 || region==5 || region==7){
		float mouth=front*oval(f,vec2(.0,.044),vec2(.037,.017));
		float corner=front*oval(f,vec2(.026,.044),vec2(.012,.013));
		float smile_weight=smoothstep(.07,.6,pose.x)*(1.-speech.y);
		v.x*=1.+.012*mouth+.014*corner*smile_weight;
		v.z-=.00165*mouth;
		if(region!=5){
			// Release the lip corners for speech and surprise.
			float ease=(1.-smoothstep(.0,.38,speech.x+speech.y))*(1.-reaction.x);
			// Keep both rims on the same arc through the last few
			// millimetres. Let the cheek take the strain on a broad grin.
			float grin=smoothstep(.25,.85,effort.z);
			float edge=front*oval(f,vec2(.028,.050),vec2(.013,.012))*ease;
			float span=smoothstep(.0,.029,abs(v.x));
			float turn=smoothstep(.015,.034,abs(v.x));
			v.x-=sign(p.x)*edge*span*mix(.00305,.00218,grin);
			v.z+=.00035*edge-.00042*mouth*(1.-grin)*ease;
			v.y+=.00028*mouth+.00044*corner-.00058*mouth*(1.-span)*ease;
			float lift=.00231+.00145*smile_weight+.00143*grin;
			float arc=.0504+lift*turn+.00113*smoothstep(-.024,.024,v.x);
			float join=mix(.31,.66,turn)*mix(1.,smoothstep(.016,.030,x),grin);
			v.y+=edge*join*clamp(arc-v.y,-.0038,.0038);
		}
	}
	if(region==2 || region==0){
		float brow=front*oval(f,vec2(.029,.127),vec2(.027,.0075));
		v.y+=(.0025+.00048*smoothstep(-.02,.02,p.x)+.001*smoothstep(.019,.042,x))*brow;
		v.z+=.0008*brow;
	}
}
