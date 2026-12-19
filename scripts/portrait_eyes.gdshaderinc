// Both islands of the eye atlas are used. Iris detail follows the gaze.
// The whites, their vessels and the soft contact shadow stay at the lids.
global uniform vec4 gas_sun;
uniform vec4 iris_tone : source_color = vec4(.38,.25,.12,1.);
uniform float convergence;

void shade_eye(vec3 p, float blink, float shade, vec3 view, vec3 surface,
		out vec3 pigment, out vec3 light) {
	float side=sign(p.x);
	float t=(face_clock(TIME)+phase*12.8)*.73;
	float fixation=floor(t)+smoothstep(.925,1.,fract(t));
	vec2 aim=vec2(.00093*sin(4.17*fixation),-.0012+.00019*cos(5.51*fixation));
	aim+=(attention-vec2(side*convergence,0.))*(1.-blink)*(1.-reaction.x);
	if(lead_id==1){
		aim.y-=(.00193+.00058*smoothstep(.0,.0015,attention.y)-.00007*side)*(1.-blink);
		aim.x+=.00022*side*(1.-blink);
	}
	if(lead_id==2)aim.y-=.00017*(1.-blink);
	vec2 center=vec2(side*iris_center,.1127);
	vec2 local=(p.xy-center)/.00586;
	vec2 iris=(p.xy-center-aim-vec2(0.,.00027))/(lead_id==1?.00612:(lead_id==0?.00583+.00022*nuance.z:.00609));
	float r=length(iris);
	float pixel=max(length(dFdx(iris)),length(dFdy(iris)));
	float fuzz=clamp(pixel*.56,.016,.29);
	float inside=1.-smoothstep(1.-fuzz,1.+fuzz,r);
	vec2 tile=side>0.?vec2(.707,.298):vec2(.291,.709);
	vec2 iris_uv=vec2(.116,-.116);
	vec3 iris_scan=texture(irises,tile+iris_uv*iris).rgb;
	vec2 outward=local/max(length(local),.001);
	vec3 white_scan=texture(irises,tile+iris_uv*outward*clamp(length(local),1.15,2.31)).rgb;
	float pupil=.438-.089*clamp(gas_sun.w,.0,1.);
	if(lead_id==1)pupil+=.088;
	float iris_mask=smoothstep(pupil-fuzz,pupil+fuzz,r);
	// Fine radial strands break into shorter, darker crypts around the
	// pupil. Soften them before they fall below a screen pixel.
	float angle=atan(iris.y,iris.x+.00001);
	float wave=angle*18.+3.4*r+phase*11.;
	float sharpness=1.-smoothstep(.018,.12,pixel);
	float grain=(.64*sin(65.*angle+8.72*r+3.72*sin(wave))
		+.48*cos(39.*angle-12.*r+sin(19.*angle))
		+.36*sin(99.*angle+sin(4.*wave)+phase*9.))*sharpness;
	float spoke=(.54*sin(wave)+.44*sin(28.*angle+cos(wave)*.87))*(1.-smoothstep(.072,.21,pixel));
	float ring=1.-smoothstep(.77-fuzz*.5,.978,r+.023*spoke);
	float corona=1.-smoothstep(pupil,.68,r-.049*spoke);
	float scatter=.95+.32*smoothstep(-.09,.76,-iris.y);
	vec3 iris_strands=iris_tone.rgb*(1.+.237*grain*ring+.18*spoke*ring);
	iris_strands=mix(iris_strands,iris_scan,lead_id==1?.072:.191);
	// Let the wearer's iris colour show through the inner ring, especially
	// for lighter eyes. A darker, irregular limbus rolls into the sclera.
	vec3 accent=lead_id==1?vec3(.538,.708,.791):vec3(.69,.448,.221);
	vec3 inner_ring=mix(iris_tone.rgb,art_color(accent),.44);
	iris_strands=mix(iris_strands,inner_ring,corona*.55);
	iris_strands*=scatter*(.376+.814*ring);
	float collar=1.-smoothstep(.016,.069+fuzz,abs(r-.562-.047*spoke));
	iris_strands+=art_color(vec3(.133,.097,.054))*collar*.58*sharpness;
	vec3 disk=mix(art_color(vec3(.018,.013,.021)),iris_strands,iris_mask);
	// Both shadows track the lid arcs in head space. The upper lid casts
	// a broad penumbra, while the lower one hugs the wet rim.
	float across=side*local.x;
	float corner=smoothstep(1.19,2.49,abs(across));
	float inner=smoothstep(1.51,2.36,-across);
	float arch=(lead_id==1?.423:.635)-.118*across*across+.058*across;
	float rim=-.818+.042*(across-.25)*(across-.25);
	arch=mix(arch+.265*reaction.x,rim,blink);
	float upper=smoothstep(-.86,.12,local.y-arch);
	float lower_lid=1.-smoothstep(-.08,.28+fuzz,local.y-rim);
	float contact=shade*(.945-.391*upper-.162*lower_lid)*(1.-.27*corner-.129*inner);
	vec3 white=mix(art_color(vec3(.751,.742,.728)),white_scan,.142);
	if(lead_id==1)white*=art_color(vec3(.829,.813,.798));
	white=mix(white,art_color(vec3(.729,.552,.481)),.29*corner+.42*inner);
	white*=1.-.064*skin_depth;
	pigment=mix(white,disk,inside)*contact;
	// Sky reflected on the convex cornea. The broad, dim window and a
	// tiny bright point move together as the view slides across the eye.
	vec2 glint=iris+view.xy*.29-(lead_id==1?vec2(.275,.138):vec2(.236,.194));
	float bead=1.-smoothstep(.035,.139+fuzz*.57,length(glint));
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
	float visible=1.-smoothstep(-.16,.115,local.y-arch);
	float flash=bead*sparkle*(lead_id==1?.678:.594);
	vec3 reflections=sky*((flash+.113*window+.048*sky_band)*visible
		+.136*tear*sparkle+.036*curve*curve);
	light=reflections*(1.-blink)*(.75+.25*clamp(gas_sun.w,.0,1.));
	light+=pigment*art_color(mix(vec3(.315,.335,.346),vec3(.365,.368,.382),inside));
}
