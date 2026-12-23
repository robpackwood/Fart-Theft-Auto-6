// Both islands of the eye atlas are used. Iris detail follows the gaze.
// The whites, their vessels and the soft contact shadow stay at the lids.
global uniform vec4 gas_sun;
uniform vec4 iris_tone : source_color = vec4(.38,.25,.12,1.);
uniform float convergence;
uniform vec2 socket_offset = vec2(.0);

void shade_eye(vec3 p, float blink, float shade, vec3 view, vec3 surface, vec3 eye_view,
		out vec3 pigment, out vec3 light) {
	float side=sign(p.x);
	float t=(face_clock(TIME)+phase*12.8)*.73;
	// Share one fixation across both eyes. Modulate the dwell time,
	// leaving fast, smooth transitions between successive targets.
	if(lead_id>0)t+=.134*sin(1.77*t)+.079*sin(.759*t);
	float fixation=floor(t)+smoothstep(.925,1.,fract(t));
	vec2 aim=vec2((lead_id>0?.00038:.00054)*sin(4.17*fixation),-.0012+.00018*cos(5.51*fixation));
	// A slow drift between fixations follows the same point with both
	// eyes. Keep the motion below a fifth of a millimetre at the cornea.
	aim+=vec2(.000091*sin(t*7.11),.000069*cos(t*5.16))*(1.-blink);
	aim+=(attention-vec2(side*convergence,0.))*(1.-blink)*(1.-reaction.x);
	if(lead_id==1){
		aim.y-=(.00056+.00029*smoothstep(.0,.0015,attention.y)-.00007*side)*(1.-blink);
		aim.x+=.00014*side*(1.-blink);
	}
	if(lead_id>0)aim.y+=(lead_id==2?.00198:-.00016)*(1.-blink);
	// Both renderers use the same aperture and globe registration.
	// Keep a small amount of natural convergence at conversational range.
	aim.y+=(lead_id==1?-.00016:(lead_id==2?-.00030:.00007))*(1.-blink);
	aim.x-=side*(lead_id>0?.00016:.00012)*(1.-blink);
	vec2 center=vec2(side*(iris_center+socket_offset.x),.1127+socket_offset.y);
	vec2 local=(p.xy-center)/.00586;
	vec2 iris=(p.xy-center-aim-vec2(0.,.00027))/(lead_id==1?.00592:(lead_id==0?.00606+.00022*nuance.z:.00615));
	// Slight foreshortening when the disc turns toward a target.
	if(lead_id>0){
		vec2 turn=aim*74.;
		iris+=turn*dot(turn,iris)*.48;
	}
	float r=length(iris);
	float pixel=max(length(dFdx(iris)),length(dFdy(iris)));
	float fuzz=clamp(pixel*.56,.016,.29);
	float inside=1.-smoothstep(1.-fuzz,1.+fuzz,r);
	vec2 tile=side>0.?vec2(.707,.298):vec2(.291,.709);
	vec2 iris_uv=vec2(.116,-.116);
	vec3 iris_scan=texture(irises,tile+iris_uv*iris).rgb;
	vec2 outward=local/max(length(local),.001);
	vec3 white_scan=texture(irises,tile+iris_uv*outward*clamp(length(local),1.15,2.31)).rgb;
	float pupil=.417-.097*clamp(gas_sun.w,.0,1.);
	if(lead_id==1)pupil+=.027;
	if(lead_id>0)pupil+=.017*sin(t*2.36)+convergence*27.;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	pupil+=lead_id>0?.032:.069;
#endif
	float softness=fuzz+(lead_id>0?.029:.0);
	float iris_mask=smoothstep(pupil-softness,pupil+softness,r);
	// Fine radial strands break into shorter, darker crypts around the
	// pupil. Soften them before they fall below a screen pixel.
	float angle=atan(iris.y,iris.x+.00001);
	float wave=angle*18.+3.4*r+phase*11.;
	float sharpness=1.-smoothstep(.018,.12,pixel);
	float grain=(.64*sin(65.*angle+8.72*r+3.72*sin(wave))
		+.48*cos(39.*angle-12.*r+sin(19.*angle))
		+.36*sin(99.*angle+sin(4.*wave)+phase*9.))*sharpness;
	float spoke=(.54*sin(wave)+.44*sin(28.*angle+cos(wave)*.87))*(1.-smoothstep(.072,.21,pixel));
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// The polar seam is periodic. Select a level from the iris footprint,
	// independent of the discontinuity at plus/minus pi.
	vec3 fibres=textureLod(iris_structure,vec2(angle/TAU+phase,r*.77),
		log2(max(1.,pixel*316.))).rgb-vec3(.495,.228,.517);
	grain=.61*grain+sharpness*(2.3*fibres.r-.85*fibres.g);
	spoke+=.82*fibres.b*(1.-smoothstep(.072,.21,pixel));
#endif
	float ring=1.-smoothstep(.77-fuzz*.5,.978,r+.023*spoke);
	float corona=1.-smoothstep(pupil,.68,r-.049*spoke);
	float scatter=.95+.32*smoothstep(-.09,.76,-iris.y);
	vec3 iris_strands=iris_tone.rgb*(1.+.237*grain*ring+.18*spoke*ring);
	iris_strands=mix(iris_strands,iris_scan,lead_id==1?.072:.191);
	// Let the wearer's iris colour show through the inner ring, especially
	// for lighter eyes. A darker, irregular limbus rolls into the sclera.
	vec3 accent=lead_id==1?vec3(.155,.221,.315):vec3(.69,.448,.221);
	vec3 inner_ring=mix(iris_tone.rgb,art_color(accent),.44);
	iris_strands=mix(iris_strands,inner_ring,corona*.55);
	iris_strands*=scatter*(.376+.814*ring);
	float collar=1.-smoothstep(.016,.069+fuzz,abs(r-.562-.047*spoke));
	iris_strands+=art_color(lead_id==1?vec3(.072,.127,.174):vec3(.133,.097,.054))*collar*.58*sharpness;
	vec3 disk=mix(art_color(vec3(.018,.013,.021)),iris_strands,iris_mask);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Keep the radial pigment visible under the upper lid.
	if(lead_id>0){
		vec3 rays=lead_id==1?vec3(.042,.083,.134):vec3(.24,.138,.062);
		float lace=1.-smoothstep(.015,.061+fuzz,abs(r-pupil-.113-.046*spoke-.028*grain));
		disk+=iris_mask*ring*art_color(rays)*(.78+.41*spoke+.78*lace*sharpness);
		// Let the stroma scatter more light from below, with an
		// irregular, dark outer ring and a warmer inner collarette.
		float crypts=smoothstep(.51,.91,spoke+.26*grain);
		disk*=1.+iris_mask*(.16*grain*ring-.32*crypts+.18*max(-iris.y,.0));
		disk+=iris_mask*lace*sharpness*(lead_id==1?vec3(.009,.012,.009):vec3(.021,.013,.004));
		inside=1.-smoothstep(.953-fuzz,1.038+fuzz,r+.011*spoke);
	}
	disk*=.56+.42*smoothstep(-.66,.38,-iris.y);
	if(lead_id==1)disk*=vec3(.876,.819,.675);
#endif
	// Both shadows track the lid arcs in head space. The upper lid casts
	// a broad penumbra, while the lower one hugs the wet rim.
	float across=side*local.x;
	float corner=smoothstep(1.19,2.49,abs(across));
	float inner=smoothstep(1.51,2.36,-across);
	float arch=(lead_id==1?.376:.54)-.116*across*across+.052*across;
	float rim=-.818+.042*(across-.25)*(across-.25);
	arch=mix(arch+.265*reaction.x,rim,blink);
	float upper=smoothstep(-.86,.12,local.y-arch);
	float lower_lid=1.-smoothstep(-.08,.28+fuzz,local.y-rim);
	float contact=shade*(.948-.429*upper-.171*lower_lid)*(1.-.27*corner-.129*inner);
	if(lead_id==2)contact*=1.18;
	if(lead_id>0){
		// A narrow lid contact and a wider lash shadow move down the
		// cornea together as the eye closes. The pupil stays readable.
		float depth=arch-local.y;
		contact*=1.-.25*(1.-smoothstep(-.26,.63,depth))-.11*exp(-abs(depth)*4.);
	}
	vec3 white=mix(art_color(vec3(.751,.742,.728)),white_scan,.142);
	if(lead_id==1)white*=art_color(vec3(.877,.854,.849));
	white=mix(white,art_color(vec3(.729,.552,.481)),.29*corner+.42*inner);
	white*=1.-.064*skin_depth;
	pigment=mix(white,disk,inside)*contact;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// In linear light flat white eye corners read as luminous, especially
	// on deep complexions. Roll the sclera into the lids at both canthi.
	float globe=1.-smoothstep(.68,2.13,abs(across));
	float penumbra=smoothstep(-.92,.19,local.y-arch);
	white*=vec3(1.,.94,.875)*((lead_id>0?.676:.496)+.39*globe-.12*skin_depth);
	white=mix(white,art_color(vec3(.52,.27,.24)),.57*inner);
	if(lead_id>0){
		float temple=smoothstep(1.21,2.47,abs(across));
		white*=vec3(1.173,.969,.866)*(1.-.29*temple);
	}
	pigment=mix(white,disk,inside)*contact*(1.-.356*penumbra-.205*lower_lid);
#endif
	// Sky reflected on the convex cornea. The broad, dim window and a
	// tiny bright point move together as the view slides across the eye.
	vec2 glint=iris+view.xy*.29-vec2(.236,.194);
	if(lead_id==0){
		glint=iris-eye_view.xy*.55+aim*31.-vec2(.219,.153);
		glint.y+=.18*glint.x*glint.x;
	}else{
		// Approximate the convex cap with its centre behind the iris.
		// A highlight travels across the pigment as the observer moves.
		vec2 reflected=eye_view.xy*.63-aim*37.;
		glint=iris-reflected-vec2(.295,.197);
		glint.y+=.21*glint.x*glint.x;
	}
	float bead=1.-smoothstep(.023,.113+fuzz*.47,length(glint*vec2(.94,1.15)));
	float sparkle=1.-smoothstep(.079,.324,pixel);
	vec2 pane_area=abs((glint-vec2(.064,.037))*vec2(1.,1.79));
	float window=1.-smoothstep(.134,.322+fuzz,max(pane_area.x,pane_area.y));
	float sky_band=1.-smoothstep(.12,.268,abs(glint.y+.071+.17*glint.x*glint.x));
	sky_band*=1.-smoothstep(.15,.872,abs(glint.x+.13));
	float curve=1.-clamp(dot(surface,view),0.,1.);
	vec3 sky=art_color(vec3(.87,.935,1.));
	// The tear meniscus glints in short arcs. It stays attached to the lid
	// when the iris turns, and vanishes as the eyelids close.
	float tear=1.-smoothstep(.008,.059+fuzz,abs(local.y-rim-.048));
	tear*=1.-smoothstep(.19,1.48,abs(across-.24));
	if(lead_id>0){
		// Break the bright line across the pupil. A wet glimmer hugs
		// the lower lid on either side of the limbus.
		float drops=exp(-pow(abs(across-1.16)*6.,2.))+.7*exp(-pow(abs(across+1.25)*5.,2.));
		tear*=drops*(1.-inside)*.61;
		window*=.47+.39*smoothstep(.01,.054,abs(glint.x-.09));
		sky_band*=.54;
	}
	float visible=1.-smoothstep(-.16,.115,local.y-arch);
	float flash=bead*sparkle*(lead_id==1?.481:(lead_id==2?.67:.48));
	vec3 reflections=sky*((flash+.072*window+.024*sky_band)*visible
		+.116*tear*sparkle+.036*curve*curve);
	light=reflections*(1.-blink)*(.75+.25*clamp(gas_sun.w,.0,1.));
	light+=pigment*art_color(mix(vec3(.315,.335,.346),vec3(.365,.368,.382),inside));
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Preserve a small wet catchlight even when the upper lid is lowered.
	vec2 pin=iris+view.xy*.23-vec2(-.32,.04);
	if(lead_id>0)pin=glint+vec2(.229,.081);
	float highlight=1.-smoothstep(.022,(lead_id>0?.082:.123)+fuzz*.75,length(pin));
	if(lead_id>0){
		light*=vec3(.846,.782,.687);
		light+=white*(1.-inside)*contact*vec3(.034,.024,.018);
		light+=pigment*(lead_id==1?vec3(.069,.082,.111):vec3(.283,.217,.123))*inside;
		// A broken reflection of the horizon over the upper pupil, below
		// the lid. The pupil and dark limbal ring remain distinct.
		float film=exp(-pow(abs(glint.y+.092)*7.,2.));
		float water=film*inside*(.47+.53*smoothstep(-.57,.76,iris.x));
		// Filter a single corneal highlight by its projected area. The
		// horizon stays below the upper lid when seen from street level.
		float footprint=clamp(pixel,.016,.54);
		vec2 reflection=glint+vec2(.018,.081);
		float spot=exp(-dot(reflection,reflection)/(.0072+.42*footprint*footprint));
		float coverage=.0072/(.0072+.42*footprint*footprint);
		float aperture=1.-smoothstep(-.019,.135,local.y-arch);
		light+=sky*((lead_id==2?.26:.192)*bead+.016*water)*visible*sparkle*(1.-blink);
		light+=sky*spot*coverage*inside*aperture*(1.-blink)*(.36+.59*clamp(gas_sun.w,0.,1.));
	}else{
		// Filter the corneal point across a street view. The iris stays
		// readable when a glint spans less than one screen pixel.
		float area=.008+.43*pixel*pixel;
		vec2 reflection=glint+vec2(.037,.084);
		float spot=exp(-dot(reflection,reflection)/area)*.008/area;
		light*=.78;
		light+=sky*spot*inside*visible*(1.-blink)*(.27+.6*clamp(gas_sun.w,.0,1.));
	}
	// Dampen the second point near the edge of a foreshortened iris.
	if(lead_id>0)highlight*=visible*inside;
	light+=sky*(1.-blink)*sparkle*((lead_id==2?.158:.094)*highlight+.038*window+.031*tear);
#endif
}
