// Work in head-local metres. Bind-space weights keep the sculpt attached
// to the same landmarks when the expression, camera or mesh LOD changes.
float oval(vec2 p, vec2 centre, vec2 radius) {
	vec2 delta=(p-centre)/radius;
	return exp(-dot(delta,delta));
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
		v.x*=1.+neck*(.091+.178*flare);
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
		v.y+=.0103*under-.003*chin+.002*angle;
		v.z+=.0107*chin-.004*under;
		v.x+=sign(p.x)*(-.0034*angle+.0027*chin*smoothstep(.0,.021,x));
		normal=normalize(normal+vec3(sign(p.x)*.145*chin,
			1.09*chin*(p.y-.012)/.016-.29*under,0.));

		// Raised cheekbone and a shallow groove from the nose to the
		// corner of the mouth. Release the smile for rounded syllables.
		float smile_weight=smoothstep(.09,.64,pose.x)*(1.-speech.y);
		float cheek=front*oval(f,vec2(.044,.082),vec2(.022,.017));
		float hollow=front*oval(f,vec2(.051,.054),vec2(.019,.021));
		float fold_x=.032-.47*(p.y-.049)-7.*(p.y-.049)*(p.y-.049);
		float fold=front*oval(f,vec2(fold_x,.056),vec2(.0048,.017));
		v.z+=.0023*cheek-.0032*hollow-.0014*smile_weight*fold;
		v.y+=.0019*smile_weight*cheek;
		v.x-=sign(p.x)*.0021*hollow;
		normal=normalize(normal+vec3(sign(p.x)*(.17*cheek*(x-.044)/.022
			-.34*fold*(x-fold_x)/.0048*smile_weight),.21*cheek*(p.y-.082)/.017,0.));

		// Round off the tip and shape the wings of the nose.
		float nose=oval(f,vec2(.0,.072),vec2(.017,.013))*smoothstep(.107,.124,p.z);
		v.z-=.001*nose;
		v.y+=.0007*nose;
		v.x*=1.+.029*nose;
	}
	if(region==0 || region==5 || region==7){
		float mouth=front*oval(f,vec2(.0,.044),vec2(.037,.017));
		float corner=front*oval(f,vec2(.026,.044),vec2(.012,.013));
		float smile_weight=smoothstep(.07,.6,pose.x)*(1.-speech.y);
		v.x*=1.+.039*mouth+.012*corner*smile_weight;
		v.z-=.00165*mouth;
		if(region!=5){
			// Let the expression rig lift the corners. A slight turn of
			// one corner is enough for the quiet smile at rest.
			v.y+=.00081*corner*smoothstep(-.015,.02,p.x)*smile_weight;
			v.y+=.00082*mouth;
		}
	}
	if(region==2 || region==0){
		float brow=front*oval(f,vec2(.029,.127),vec2(.027,.0075));
		v.y+=(-.0038+.0012*smoothstep(-.02,.02,p.x)+.002*smoothstep(.019,.042,x))*brow;
		v.z+=.0022*brow;
	}
}
