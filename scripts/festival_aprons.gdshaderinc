// Front bib, crossed ties, stitched patch and the screen print on the back.
uniform int stall = 0;

float fair_stroke(float p,float width){
	return 1.-smoothstep(width-.0015,width+.0015,abs(p));
}

vec3 festival_livery(vec3 cloth,vec3 local,float front,float back,float apron_grain){
	vec3 cotton=art_color(vec3(.993,.945,.809));
	vec3 dye=jacket.rgb;
	vec3 bib_blue=art_color(vec3(.064,.105,.164));
	if(stall>1){
		dye=stall==2?art_color(vec3(.924,.067,.165)):(stall==3?art_color(vec3(.074,.653,.89)):art_color(vec3(.99,.655,.053)));
		cloth=mix(dye,cotton,.14)*(1.+apron_grain);
	}
	vec2 p=local.xy;
	float x=abs(p.x);
	float h=p.y;
	float curve=clamp((1.17-h)*.52,.0,.058);
	float bib=front*step(h,1.26)*step(.79,h)*step(x,.136+curve);
	float ties=fair_stroke(x-.111+.061*smoothstep(1.22,1.46,h),.016)*smoothstep(1.164,1.26,h);
	float waist=fair_stroke(h-.978,.023);
	float cross_back=fair_stroke(x-abs(h-1.166)*.87,.019)*back*step(.977,h);
	float checker=mod(floor(p.x*56.)+floor(p.y*56.),2.);
	float check_band=(fair_stroke(h-.979,.02)+fair_stroke(h-1.235,.008))*bib;
	float edges=fair_stroke(x-(.127+curve),.0019)*bib;
	float apron=max(max(bib,max(ties,cross_back)),waist);
	vec3 work=mix(bib_blue,dye,stall==1?.318:.731);
	work=mix(work,cotton,(.146+checker*.754)*check_band+.49*edges);
	float pocket=step(x,.104)*fair_stroke(h-.882,.053);
	work*=1.-.16*pocket;
	work=mix(work,cotton,.45*step(x,.104)*fair_stroke(h-.931,.002));
	float bars=fair_stroke(x-.09,.016)*back*step(1.054,h)*step(h,1.235);
	vec2 badge=vec2(p.x,h-1.112);
	float r=length(badge);
	float emblem=1.-smoothstep(.087,.09,r);
	float sun=fair_stroke(length(badge),.065);
	float hotdog=fair_stroke(length(vec2(max(abs(p.x)-.035,0.),badge.y-.279*p.x)),.022);
	float yellow=fair_stroke(badge.y-.279*p.x-.007*sin(p.x*192.),.0031)*hotdog;
	vec3 mark=mix(cotton,dye,sun);
	mark=mix(mark,cotton,hotdog);
	mark=mix(mark,art_color(vec3(.905,.242,.101)),yellow);
	work=mix(work,mark,emblem*front);
	float team=step(2.,float(stall));
	vec3 base=mix(cloth,work*(.91+apron_grain),apron);
	base=mix(base,cotton,bars*team);
	return mix(base,mark,emblem*team*back);
}
