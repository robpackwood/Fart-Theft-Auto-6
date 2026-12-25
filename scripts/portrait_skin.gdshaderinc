// The two head families share mouth UVs but have different landmarks.
// Use the lip loops themselves to move the seam with speech, including
// the inward turn at the edge of a smile. All positions are bind space.
void resident_skin(vec2 at,vec2 uv, float face,float lip,float cheek,
		float grain,float fine,float ridges,float stubble_mask, inout vec3 skin,inout float ao) {
	float dark=skin_depth;
	vec3 tone=resident_tone.rgb*(1.+.11*grain+.064*fine);
	// The secondary scan can carry a different undertone, especially at
	// the tip of the nose. Match chroma to the body while retaining the
	// scan's local contrast, including freckles and the folds of the ear.
	vec3 luma=vec3(.27,.62,.11);
	float value=dot(skin,luma)/max(.001,dot(tone,luma));
	vec3 matched=tone*mix(1.,clamp(value,.51,1.46),.64);
	float nostril=oval(at,vec2(.009,.067),vec2(.014,.006))*face;
	float tip=oval(at,vec2(.0,.076),vec2(.018,.014))*face;
	float eyes=oval(at,vec2(iris_center,.11),vec2(.021,.009))*face;
	float weight=.21+.204*dark+.071*cheek+(.17+.141*dark)*tip;
	weight*=1.-.91*max(max(eyes,nostril),max(stubble_mask,lip));
	// Balance the open parts of the cheeks and chin against the
	// wearer's actual skin tone. Keep the fine pattern in the scan.
	float chin_pad=oval(at,vec2(.007,.024),vec2(.036,.014))*face;
	float skin_zone=face*(1.-max(stubble_mask,max(eyes,max(nostril,lip))));
	float raw=clamp(value,.51,1.33);
	vec3 neutral=tone*(.64+.36*raw+.043*fine+.036*grain);
	skin=mix(skin,matched,weight);
	skin=mix(skin,neutral,(.173+.37*chin_pad+.051*cheek)*skin_zone);
	skin*=mix(vec3(.985,1.041,1.052),vec3(.955,1.054,1.086),dark);
	// Vary the warm cheek and cooler thin skin beneath the eyes with
	// each resident's complexion. Reuse filtered pigment from the scan.
	float pad=oval(at,vec2(iris_center+.004,.098),vec2(.021,.0065))*face;
	skin*=1.+vec3(-.064,-.061,.016)*pad*(.58+.62*age)
		+vec3(.028,-.031,-.009)*cheek*(.79+.39*nuance.z+fine);
	float centre=mouth_height;
	float delta=at.y-centre;
	float chin=smoothstep(-.022,-.006,delta);
	float around=face*chin*(1.-smoothstep(.01,.024,delta))*(1.-smoothstep(.02,.038,at.x));
	float width=smoothstep(.008,.024,at.x);
	float uv_lip=uv.x;
	float bottom=smoothstep(.735,.769,uv_lip);
	float fold=exp(-pow(abs(at.x-.005)*238.,2.));
	float turn=(1.-width)*(.0011*nuance.x-.0023*fold);
	float margin=.708+.012*width+turn;
	float edge=smoothstep(margin,margin+.012,uv_lip)*(1.-smoothstep(.786-.008*width,.796-.008*width,uv_lip));
	edge*=1.-smoothstep(.015,.026,at.x);
	float seam=smoothstep(.735+.008*width,.749+.004*width,uv_lip)
		*(1.-smoothstep(.759-.003*width,.778-.009*width,uv_lip));
	// Keep lip pigment tied to the resident's palette. The lower lip
	// catches more light, while the upper lip retains more pigmentation.
	vec3 blush=art_color(mix(vec3(.678,.336,.324),vec3(.458,.228,.211),dark));
	vec3 vermilion=mix(tone,blush,.48+.178*bottom+.116*nuance.y);
	vermilion*=.858+.167*bottom+.146*grain+.086*fine+.054*ridges;
	vec3 flesh=mix(tone,skin,.38+.29*stubble_mask);
	vec3 natural=mix(flesh,vermilion,edge);
	float line=seam*(1.-smoothstep(.016,.026,at.x));
	natural*=1.-.338*line;
	natural*=1.-.109*oval(at,vec2(.022,centre),vec2(.005,.003));
	skin=mix(skin,natural,around*(.681+.22*edge));
	// Preserve cavity shading towards the corners during speech.
	ao=mix(ao,.959-.192*line,around*(.31+.299*edge)*(1.-.42*width));
	// The rim of the nostril and the philtrum have very different gloss.
	float upper=oval(at,vec2(.005,centre+.014),vec2(.013,.005))*face;
	skin=mix(skin,flesh*(1.-.1*stubble_mask),.38*upper);
	float crest=oval(at,vec2(.0,centre-.0036),vec2(.011,.0022))*face;
	skin*=1.+vec3(.064,.044,.041)*crest-.06*oval(at,vec2(.0,centre-.011),vec2(.012,.004))*face;
	// Slightly different highlights on the bridge and side plane.
	skin*=1.+vec3(.052,.026,.017)*oval(at,vec2(.001,.084),vec2(.005,.019))*face
		-.049*oval(at,vec2(.012,.081),vec2(.006,.012))*face;
}

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
// These masks live on the unposed skin. The lid and lip loops carry them
// along as the jaw opens and the cheek rises, including on the crowd LODs.
void skin_folds(vec2 f,float face,float fine,float pore,float grain,vec3 dx,vec3 dy,
		inout vec3 pigment,inout vec3 normal) {
	float side=sign(rest.x);
	float maturity=clamp(age+.17*nuance.x,0.,1.);
	float smile_push=smoothstep(.02,.71,expression)*(1.-speech.y);
	float raised=clamp(.29+.32*maturity+.69*smile_push,0.,1.);
	float wear=.22+.55*maturity+.42*smile_push;
	float y=f.y+.00058*grain+.00033*pore;
	float x=f.x+.00031*grain;
	float upper=lead_id==2?.048:mouth_height;
	float track=.0155+.72*(.068-y)-9.*(.068-y)*(.068-y);
	float fold=oval(vec2(x,y),vec2(track,.057),vec2(.00146,.0125));
	float mound=oval(f,vec2(track+.004,.059),vec2(.004,.014));
	float corner=oval(f,vec2(.024,upper+.001),vec2(.0038,.0037));
	float under=oval(f,vec2(.002,upper-.012),vec2(.014,.0043));
	float alar=oval(f,vec2(.0106,.067+.21*(x-.010)),vec2(.0049,.002));
	float tear_trough=.101+.22*(x-iris_center)+9.*(x-iris_center)*(x-iris_center);
	float trough=oval(vec2(x,y),vec2(iris_center-.002,tear_trough),vec2(.016,.0015));
	float roll=oval(f,vec2(iris_center,tear_trough+.0033),vec2(.014,.0022));
	float socket=oval(f,vec2(iris_center,.116),vec2(.021,.011));
	float crease=oval(f,vec2(iris_center,.1196-15.*(x-iris_center)*(x-iris_center)),
		vec2(.015,.00077))*(1.-closure);
	float temple=oval(f,vec2(.052,.108),vec2(.008,.008));
	float spread=x-.045;
	float ray=exp(-abs(y-.110+.32*spread+12.*spread*spread)*1720.);
	ray+=.84*exp(-abs(y-.112-.087*spread)*1640.)+.62*exp(-abs(y-.113-.43*spread)*1940.);
	float fan=temple*ray*wear;
	float forehead=oval(f,vec2(.012,.153),vec2(.041,.013));
	float brow_y=y+.0012*sin(rest.x*92.+phase)+.66*x*x;
	float furrow=forehead*(exp(-abs(brow_y-.156)*1040.)
		+.68*exp(-abs(brow_y-.149+.0008*side)*1240.))*(maturity+.84*reaction.x);
	float small=face*fine;
	float blood=oval(f,vec2(.043,.081),vec2(.026,.016))
		+.71*oval(f,vec2(.004,.074),vec2(.017,.011));
	// Light passes through the thin edges of a fold. The warmer shadow
	// under its lip gives way to a narrow band of exposed cheek.
	if(lead_id>0)blood*=.23;
	if(lead_id==1){
		corner*=.26;
		fold*=.48+.48*smile_push;
	}
	if(lead_id==2){
		// Preserve the crease at the eyelid margin but ease the secondary
		// trough and smile folds when the cheek is at rest.
		socket*=.44;
		trough*=.18;
		roll*=.42;
		fold*=.39+.64*smile_push;
		fan*=.41;
		under*=.44;
		alar*=.29;
	}
	pigment*=1.+face*(vec3(.108,-.071,-.084)*blood*(.79+.48*grain)
		-vec3(.105,.16,.19)*socket-.23*under-.33*alar-.21*corner);
	float indent=raised*.19*fold+.16*wear*trough+.28*crease+.22*fan+.101*furrow;
	if(lead_id==0 && age>.52){
		float years=smoothstep(.52,.99,age);
		float fold_y=y-.00064*side;
		float down=upper-fold_y;
		float crease_x=.024+.26*down-12.*down*down;
		float corner_fold=oval(vec2(x,fold_y),vec2(crease_x,upper-.006),vec2(.0013,.009));
		float suborbital=oval(vec2(x,y),vec2(iris_center+.004,tear_trough-.0045),vec2(.014,.0017));
		float ridge=oval(f,vec2(.038,.093),vec2(.015,.003));
		indent+=years*(.184*raised*fold+.134*trough+.119*fan+.098*furrow+.099*corner_fold+.117*suborbital);
		roll+=years*(.71*ridge+.63*roll);
		pigment*=1.-face*years*(.031*socket+.061*corner);
	}
	if(lead_id==1){
		float tail=oval(f,vec2(.054,.108),vec2(.012,.008));
		float roll_y=.100+.16*spread+20.*spread*spread;
		float pouch=oval(f,vec2(.036,roll_y),vec2(.017,.0018));
		indent+=.13*pouch+.23*tail*ray*wear;
	}
	pigment*=1.+small*(.105*raised*mound+.089*roll-vec3(.86,1.,1.02)*indent);
	// Perturb in the surface's own directions, independent of camera roll.
	// The height field is in metres and fades before a fold is subpixel.
	float h=small*(.00021*raised*mound+.00012*roll-.00047*indent);
	vec3 a=cross(dy,normal),b=cross(normal,dx);
	float det=dot(dx,a);
	vec3 gradient=(a*dFdx(h)+b*dFdy(h))*sign(det)/max(abs(det),1.e-10);
	normal=normalize(normal-gradient*min(1.,.33/max(.001,length(gradient))));
}

// Broad light reflected from the street and a cooler strip of open sky.
// Keep pigment in bind space and light in world space, so highlights travel
// across the face independently of the complexion during speech and turns.
void dermis(vec2 f,float face,float cheek,float nose,float ear,float lip,
		float socket,float throat,float grain,float pore,float near_skin,float beard,
		vec3 n,vec3 eye,mat3 camera,vec2 skin_uv,inout vec3 pigment,inout vec3 indirect,inout float finish) {
	float bone=oval(f,vec2(.046,.084),vec2(.024,.016))*face;
	float orbit=oval(f,vec2(iris_center,.115),vec2(.021,.009))*face;
	float hollow=oval(f,vec2(.049,.05),vec2(.021,.017))*face;
	float ala=oval(f,vec2(.010,.067),vec2(.005,.0028))*face;
	float bridge=oval(f,vec2(0.,.092),vec2(.007,.022))*face;
	float arch=oval(f,vec2(.033,.124),vec2(.021,.0055))*face;
	float flush=(.61*bone+.41*cheek+.53*ear+.39*nose+.24*lip)*(.76+grain+.23*pore);
	if(lead_id==1)flush*=1.-.42*max(bone,cheek);
	if(lead_id==2)flush*=.56;
	float mottling=(.128*grain+.067*pore)*near_skin*(1.-.63*socket);
	if(lead_id==2)mottling*=.71;
	if(lead_id>0){
		pigment*=vec3(1.016,1.011,1.018)+vec3(.039,-.022,-.031)*flush+.67*mottling;
		pigment*=1.+.035*bridge-.043*orbit-.023*hollow-.045*arch-.069*ala;
	}else{
		pigment*=vec3(1.069,.974,.891)+vec3(.114,-.058,-.097)*flush+mottling;
		pigment*=1.+.058*bridge-.062*orbit-.103*hollow-.08*arch-.18*ala;
	}
	// The two spare blend components carry the baked cosine integral
	// and thin-tissue transmission. These are per head, including the ears.
	float occluded=skin_transport.x;
	float transmission=skin_transport.y;
	if(lead_id>0){
		// Matched Cycles rays on the final lift and jaw contour replace
		// the coarser vertex lighting up close. Release the creases at
		// the moving eyelids and soften the edge beside the nostril.
		vec3 light=1.-texture(head_light,skin_uv,.84).rgb;
		// Use the same jaw and smile weights as the rig. Speech opens
		// the lip seam differently from the smaller gape in a grin.
		float voice=max(smoothstep(.012,.48,speech.x),smoothstep(.277,.62,jaw_open));
		float smile_weight=smoothstep(.16,lead_id==2?.657:.51,expression);
		smile_weight*=1.-.69*(1.-smoothstep(.0,.181,jaw_open))*lip;
		vec3 smiles=1.-texture(smile_light,skin_uv,.42).rgb;
		vec3 spoken=1.-texture(voice_light,skin_uv,.42).rgb;
		vec3 posed=mix(mix(light,smiles,smile_weight),spoken,voice);
		light=mix(light,posed,face*(1.-smoothstep(.087,.111,f.y)));
		// The high-resolution facial atlas stops at the old neck seam.
		// Use the new per-vertex Blender rays throughout the repair.
		float influence=near_skin*(1.-.73*closure*socket)*(1.-smoothstep(.04,.76,throat));
		float cavity_light=clamp(.32*light.r+.68*light.g,.0,.76);
		occluded=mix(occluded,cavity_light,.64*influence);
		transmission=mix(transmission,light.b,.71*influence);
		finish+=influence*(.057*light.r-.037*light.b);
	}
	occluded*=1.-.58*lip*jaw_open;
	if(lead_id==2){
		float eyelid=oval(f,vec2(iris_center,.108),vec2(.024,.015));
		occluded*=1.-.55*eyelid;
		// This fixture follows her head in every outfit. The field contains
		// only light blocked by the frame, after subtracting the bare face.
		vec3 shade=texture(frame_light,skin_uv,1.47).rgb;
		float overhead=clamp(gas_sun.w,.0,1.)*max(.0,gas_sun.y);
		float pads=.37*shade.r+.26*shade.g+.21*overhead*shade.b;
		occluded+=min(.42,pads)*near_skin;
		finish+=.058*shade.g*near_skin;
	}
	float concave=max(.0,skin_curve);
	pigment*=1.-vec3(.48,.63,.69)*occluded;
	// The collar has a gentle continuous bend, unlike the tight
	// creases of the lip. Preserve broad occlusion under the jaw.
	pigment*=1.-(.088*concave+.022*skin_curve)*near_skin*(1.-.94*throat);
	float line=f.y-.099-7.8*(f.x-iris_center)*(f.x-iris_center);
	float bag=oval(f,vec2(iris_center+.007,.099),vec2(.018,.006))*face;
	if(lead_id==2)bag*=.19;
	pigment*=1.-bag*(.048+.16*age)*exp(-abs(line)*628.)-(lead_id>0?.094:.27)*throat;
	float chin_shadow=smoothstep(-.071,.008,rest.y)*(1.-smoothstep(.006,.028,rest.y))
		*smoothstep(-.013,.044,rest.z)*(1.-smoothstep(.046,.078,rest.z));
	pigment*=1.-(lead_id>0?.203:.33)*chin_shadow;
	float sun=clamp(gas_sun.w,.0,1.);
	vec3 sky=camera*normalize(vec3(-.82,.64,.51));
	vec3 warm=camera*normalize(vec3(.79,.37,.17));
	float key=max(.0,dot(n,sky));
	float reflected=max(.0,dot(n,warm));
	float top=dot(n,camera[1]);
	float grazing=1.-clamp(dot(n,eye),.0,1.);
	float spec=clamp(.83+.35*nose+.21*lip-.29*beard+.59*grain-.46*pore,.22,1.5);
	finish=clamp(finish-.056+.068*pore,.24,.92);
	// Two broad lobes under the direct light shader. Broadband fill keeps
	// dark complexions readable even with the sun behind the head.
	float sheen=max(.0,dot(n,normalize(sky+eye)));
	float film=max(.0,dot(n,normalize(warm+eye)));
	float protect=(1.-.22*orbit-.08*throat)*(1.-.45*beard)*(1.-.74*occluded);
	float response;
	indirect*=.62;
	vec3 fill;
	if(lead_id>0){
		fill=skin_light(pigment,n,eye,camera,sun,response);
	}else{
		response=mix(.754,.94,key)+.091*skin_depth;
		fill=pigment*vec3(1.,.74,.555)*(.21*reflected+.076*max(.0,top));
		fill+=pigment*vec3(1.,.895,.819)*(.515+.28*skin_depth)*key;
		fill*=.29+.71*sun;
		fill+=response*pigment*vec3(.39,.219,.114)*reflected*(1.-sun);
		float shared;
		vec3 light=skin_light(pigment,n,eye,camera,sun,shared);
		fill=mix(fill,light,.54-.34*skin_depth);
		response=mix(response,shared,.49-.36*skin_depth);
	}
	pigment*=response;
	vec3 sheen_light=vec3(.94,.949,1.)*spec*(.032*pow(sheen,19.)+.097*pow(sheen,86.));
	sheen_light+=vec3(1.,.769,.56)*spec*.041*pow(film,35.);
	sheen_light+=vec3(1.,.766,.53)*.124*grazing*grazing*max(.0,.48+top);
	if(lead_id==0){
		float chin=oval(f,vec2(.012,.023),vec2(.032,.019))*face;
		sheen_light*=1.-.54*chin-.21*cheek;
	}
	if(lead_id==2){
		float cheek_turn=oval(f,vec2(.025,.094),vec2(.022,.009))*face;
		float cheek_side=oval(f,vec2(.022,.072),vec2(.018,.016))*face;
		sheen_light*=1.-max(.84*cheek_turn,.61*cheek_side);
	}
	indirect+=(fill+sheen_light*(.29+.71*sun))*protect*cavity;
	indirect+=street_reflection(n,eye,camera,sun,reaction.z)*protect*cavity*(.64+.27*ear);
	float through=transmission*(.14+ear+.28*nose+.25*lip);
	float backlight=max(.0,-dot(eye,camera*gas_sun.xyz));
	indirect+=vec3(.245,.048,.016)*sun*through*backlight;
	indirect+=pigment*vec3(.16,.098,.067)*throat*(.41+.59*sun);
}
#endif
