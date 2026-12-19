// The four cells of one block share an unbroken courtyard. Paving starts
// at the edge of the public walk and carries the existing normal scans.
void court_surface(float style,vec2 p,vec2 drift,float pixel,float dist,float stone,float grit,
		vec3 tar,vec3 tar_norm,inout vec3 ground,inout vec3 bump,inout vec3 scan,inout float gloss){
	vec2 mid=mod(p+23.,46.)-23.;
	vec2 d=abs(mid);
	float crossway=min(d.x,d.y);
	float along=max(d.x,d.y);
	float border=1.-smoothstep(15.89,16.072,along);
	float aa=clamp(pixel*.51,.003,.157);
	float near=1.-smoothstep(.031,.174,pixel);
	float middle=1.-smoothstep(.068,.42,pixel);
	float detail=1.-smoothstep(87.,191.,dist);
	float seed=mineral_hash(floor((p+23.)/46.));
	vec2 lane=d.x<d.y ? vec2(mid.x,mid.y) : vec2(mid.y,mid.x);

	if(style<2.5){
		// Loading courts. Keep the centre crossing clear for passing cars.
		float width=3.33+.61*seed;
		float inner=1.-smoothstep(width-aa,width+aa,crossway);

		vec3 tarmac=tar*(.82+.43*seed);
		float wash=clamp(.46+grit+stone*.29+drift.y,.0,1.);
		float track=abs(crossway-1.237+.36*drift.x);
		float stained=(1.-smoothstep(.0,.376,track))*wash;
		tarmac*=1.-.38*stained;
		if(detail>.0){
			float edge=abs(crossway-width+.277);
			float stripe=1.-smoothstep(.044-aa,.061+aa,edge);
			float slot=1.-smoothstep(.038-aa,.052+aa,abs(crossway-width+.502));
			float beat=fract((along+.13)*.546);
			slot*=smoothstep(.68,.7,beat);
			float crossing=smoothstep(3.924,4.181,along);
			float hatch=abs(fract((mid.x+mid.y)*.817)-.5);
			float box=max(abs(mid.x),abs(mid.y));
			float keep=1.-smoothstep(.042-aa,.06+aa,abs(box-2.9));
			keep+=.6*(1.-smoothstep(.031-aa,.045+aa,hatch))*(1.-smoothstep(2.72,2.86,box));
			float stripe_mask=clamp(max(keep,(stripe+slot)*crossing),.0,1.);
			float scuff=clamp(.794+grit*1.5+stone*.396+.48*drift.x,.22,.97);
			vec3 mark=mix(vec3(.988,.71,.174),vec3(.92,.893,.811),crossing*step(.53,seed));
			tarmac=mix(tarmac,art_color(mark),stripe_mask*scuff*middle*detail);
			// Cast iron drains. Two long rails with repeated open slots.
			float grate=abs(mod(along+1.6,5.68)-2.84);
			vec2 rel=vec2(abs(crossway-width+.121),grate);
			float cut=max(rel.x-.105,rel.y-.404);
			float bars=step(.478,fract(along*21.4))*step(rel.x,.073)*step(rel.y,.359);
			vec3 iron=vec3(.137,.162,.181)*(.43+.63*wash-.379*bars*near);
			tarmac=mix(tarmac,art_color(iron),(1.-smoothstep(-aa,aa,cut))*middle*crossing);
		}
		ground=mix(ground,tarmac,inner);
		bump=mix(bump,tar_norm,inner);
		scan*=1.-.79*inner;
		gloss=mix(gloss,.78-.095*stained,inner);
	}else if(style<3.5){
		// Alternating pairs of brick stretchers set in a basket weave.
		vec2 around=p*2.014;
		vec2 pair=floor(around);
		bool across=mod(pair.x+pair.y,2.)<1.;
		vec2 unit=(across ? around.xy : around.yx)*vec2(1.,2.);
		vec2 line=min(fract(unit),1.-fract(unit))*vec2(.497,.248);
		float bevel=1.-smoothstep(.002,.017+.29*aa,min(line.x,line.y));
		float clay=mineral_hash(floor(unit)+vec2(.5,2.9)*float(across));
		vec3 batch=mix(vec3(.84,.59,.486),vec3(.895,.821,.758),seed);
		ground*=art_color(batch)*(1.12+.33*grit+.41*(clay-.5)*middle-.375*bevel*near);
		float cut=abs(crossway-3.68);
		float edge=(1.-smoothstep(.125,.136+aa,cut))*smoothstep(3.51,3.67,along);
		ground=mix(ground,ground.bgr*.32+vec3(.049),edge*.926);
		bump.xy+=(step(vec2(.5),fract(unit))-.5)*bevel*near*.14;
		gloss=.756+.018*clay;

	}else{
		// Inlaid compass rose in a terrazzo arcade. Anchor it to the
		// block centre so its four quarters meet at the quadrant seams.
		vec3 onyx=art_color(vec3(.075,.20,.252));
		vec3 brass=art_color(vec3(.913,.632,.263));
		float r=length(d);
		float steps=mod(crossway,.597);
		float floorline=1.-smoothstep(.019,.024+aa,abs(steps-.299));
		float band=1.-smoothstep(.137,.161+aa,abs(crossway-3.329));
		float inset=1.-smoothstep(.01,.061+aa,abs(crossway-3.032));
		vec3 bed=ground*mix(vec3(.81,.881,.889),vec3(1.22,1.031,.88),seed);
		bed*=1.-.267*floorline*middle;
		bed=mix(bed,mix(onyx,brass,inset),clamp(band+inset,0.,1.));
		if(r<4.5){
			float angle=atan(mid.y,mid.x+.0001);
			float radial=fract(angle*8./TAU);
			float star=(.36+.64*abs(2.*radial-1.));
			float arrow=1.-smoothstep(-aa,aa,r-star*2.91);
			float rim=abs(r-3.47);
			float ring=1.-smoothstep(.302,.32+aa,rim);
			float field=1.-smoothstep(3.918,3.941+aa,r);
			float pin=1.-smoothstep(.031,.056+aa,abs(rim-.246));
			float mark=1.-smoothstep(.023,.034+aa,abs(fract(angle*48./TAU)-.5));
			vec3 crest=mix(onyx,mix(brass,brass*.47,step(.5,radial)),arrow);
			crest=mix(crest,brass,clamp(pin+ring*mark*middle+1.-smoothstep(.466,.49+aa,r),.0,1.));
			bed=mix(bed,crest*(.969+grit*.49+stone*.157),field);
		}
		ground=mix(ground,bed,border);
		gloss=.517;

	}
	if(detail>0.){
		// Set inspection covers off the wheel tracks.
		vec2 cover=vec2(lane.x+.589,lane.y-7.923);
		float r=length(cover);
		float disc=1.-smoothstep(.35-aa,.38+aa,r);
		float seal=abs(r-.317);
		vec2 diamond=fract(vec2(dot(cover,vec2(1.,1.)),cover.x-cover.y)*18.);
		float knurl=step(.7,max(diamond.x,diamond.y));
		float ring=1.-smoothstep(.005,.019+aa,seal);
		vec3 iron=vec3(.294,.292,.284)*(.83+grit+.367*knurl*near-.48*ring);
		ground=mix(ground,art_color(iron),disc*middle*detail);
	}
	gloss=clamp(gloss,.25,.92);
}
