// Both islands of the eye atlas are used. Iris detail follows the gaze.
// The whites, their vessels and the soft contact shadow stay at the lids.
global uniform vec4 gas_sun;
global uniform vec3 gas_sky;
global uniform vec3 gas_horizon;
uniform vec4 iris_tone : source_color = vec4(.38,.25,.12,1.);
uniform float convergence;
uniform vec2 socket_offset = vec2(.0);

void shade_eye(vec3 p, float blink, float shade, vec3 eye_view, mat3 head, float laugh,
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
	// Trace the viewing ray through the cornea to pigment behind it.
	// Work in apparent iris radii. The limbus meets the sclera about
	// 3 mm behind the pole of a 7.8 mm spherical cap.
	vec2 turn=aim*72.;
	iris+=turn*dot(turn,iris)*.48;
	vec2 pole=.737*iris;
	float sag=sqrt(max(.38,1.-dot(pole,pole)));
	vec3 cap_normal=normalize(vec3(pole+turn,sag-dot(pole,turn)));
	vec3 fluid=refract(-eye_view,cap_normal,.745);
	float path=max(.0,.539-1.36*(1.-sag))/max(.49,-fluid.z);
	vec2 plane=iris+path*fluid.xy;
	iris=mix(iris,plane,1.-smoothstep(.81,1.08,length(iris)));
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
	float x2=across*across;
	float arch=.51-.119*x2+.041*across;
	float rim=-.872+.061*x2;
	// Quadratic fits to the visible cornea in the resting and smiling
	// sculpts (lid_fit.gd). Both margins move when the cheeks rise.
	if(lead_id==1){
		float nasal=1.-smoothstep(-1.84,-1.19,across);
		arch=.342-.14*x2-.064*across-.39*nasal-laugh*(.255-.041*x2);
		rim=-1.036+.079*x2-.026*across+.146*laugh+.145*nasal;
	}else if(lead_id==2){
		arch=.899-.173*x2+.041*across-.035*laugh;
		rim=-.637+.067*x2+.016*across+.066*laugh;
	}
	arch=mix(arch+.265*reaction.x,rim,blink);
	float upper=smoothstep(-.86,.12,local.y-arch);
	float lower_lid=1.-smoothstep(-.064,.38+fuzz,local.y-rim);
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
	// The lacrimal fold is tucked into the nasal corner. The lower
	// meniscus follows the moving line where the lid meets the globe.
	float corner_fold=1.-smoothstep(.076,.21+fuzz,abs(across+1.684+.51*(local.y+.408)));
	float film=local.y-rim;
	float margin=1.-smoothstep(.005,.097+fuzz,abs(film-.031));
	white=mix(white,art_color(vec3(.55,.296,.265)),.53*inner+.25*corner_fold);
	float edge=smoothstep(.55,1.86,abs(across));
	white*=1.-.187*edge-.096*lower_lid;
	// A trace of the actor's vascular pattern at the canthi, stretched
	// along the curve of the globe. Mipmaps merge the fine branches.
	vec2 vessels_uv=vec2(across*.083,local.y*.223+.018*x2)+vec2(phase,side*.178);
	float vessels=texture(complexion_field,vessels_uv).r-.5;
	white*=1.+vec3(.123,-.32,-.436)*edge*vessels;
	float radial_falloff=smoothstep(.65,1.25,r);
	contact*=1.-.14*radial_falloff-.23*smoothstep(-.32,.015,local.y-arch);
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
	// The wet cornea reflects the street above the iris. Sample sky in
	// world space with a smooth transition to the wider scleral curve.
	vec3 globe_normal=normalize(vec3(.46*local,1.));
	vec3 wet_normal=normalize(mix(cap_normal,globe_normal,smoothstep(.76,1.24,r)));
	vec3 ray=normalize(head*reflect(-eye_view,wet_normal));
	float sun=clamp(gas_sun.w,.0,1.);
	float visible=(1.-blink)*(1.-smoothstep(-.17,.062,local.y-arch));
	float sparkle=1.-smoothstep(.078,.29,pixel);
	float footprint=clamp(pixel,.012,.46);
	vec3 blue=art_color(vec3(.861,.925,1.));
	vec3 vault=art_color(mix(gas_horizon,gas_sky,smoothstep(.01,.63,ray.y)));
	float ceiling=smoothstep(.018,.234+footprint,ray.y);
	float sky_falloff=1.-smoothstep(.34,.93,ray.y);
	vec3 sky=vault*ceiling*(.028+.034*sky_falloff);
	float spot_area=.006+.52*footprint*footprint;
	float key=exp(-max(.0,1.-dot(ray,gas_sun.xyz))/spot_area)*.006/spot_area;
	// Broad window interrupted by the mullion. The key and small
	// triangular reflection are area-filtered at street scale.
	vec2 pane=cap_normal.xy-eye_view.xy*.548-vec2(.166,.045);
	pane.y+=.43*pane.x*pane.x;
	float lens=.0035+.24*footprint*footprint;
	float point=exp(-dot(pane,pane)/lens)*.0035/lens;
	vec2 rect=abs((pane+vec2(.048,.012))*vec2(.52,1.46));
	float pane_light=1.-smoothstep(.061,.142+fuzz,max(rect.x,rect.y));
	pane_light*=.34+.66*smoothstep(.0,.034+fuzz,abs(pane.x+.108));
	float beads=exp(-pow(abs(across-.895)*4.,2.))+.8*exp(-pow(abs(across+1.32)*4.6,2.));
	float line=(1.-smoothstep(.009,.049+.43*fuzz,abs(film-.063)))*beads;
	vec3 gleam=blue*(.874*point+.079*pane_light*sparkle)*inside;
	gleam+=sky+art_color(vec3(1.,.91,.74))*key*sun*.84;
	float ridge=margin*.39*sparkle*(1.-blink);
	pigment=mix(pigment,art_color(vec3(.452,.259,.22))*shade,ridge);
	light=pigment*art_color(mix(vec3(.315,.335,.346),vec3(.365,.368,.382),inside));
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	if(lead_id>0){
		light*=vec3(.846,.782,.687);
		light+=white*(1.-inside)*contact*vec3(.034,.024,.018);
		light+=pigment*(lead_id==1?vec3(.069,.082,.111):vec3(.283,.217,.123))*inside;
	}else{
		light*=.78;
	}
#endif
	light+=(gleam*visible+blue*line*.23*sparkle*(1.-blink))*(.65+.35*sun);
}
