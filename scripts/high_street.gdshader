shader_type spatial;
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"

float room_lottery(vec2 id){return mineral_hash(id);}
#include "res://scripts/after_hours.gdshaderinc"
global uniform vec4 gas_sun;
global uniform vec3 gas_sky;
global uniform vec3 gas_horizon;
uniform sampler2D grain_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D zinc : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 side;
varying flat vec3 trim;
varying flat float address;
varying flat float material;
varying vec3 pos_m;

void vertex() {
	local=VERTEX;
	side=NORMAL;
	pos_m=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	trim=INSTANCE_CUSTOM.rgb;
	address=INSTANCE_CUSTOM.a;
	material=round(UV.x);
	float shift=fract(address*12.7);
	if(material==11.) {
		if(shift<.37)VERTEX=vec3(0.);
		else {
			VERTEX.x+=.41*(shift-.6);
			VERTEX.y-=max(0.,1.137-local.y)*.51*(shift-.66);
		}
	}
	if(material==9.||material==15.) {
		float wind=sin(TIME*2.+pos_m.x*.59+pos_m.z*.44)+.62*sin(TIME*3.14+pos_m.y);
		float weight=abs(local.y-1.08);
		VERTEX.y+=(.36-shift)*.58*weight;
		VERTEX.xz+=vec2(.066,.037)*wind*weight;
	}
}

float hand(vec2 d,float clock,float r,float w,float aa){
	vec2 axis=vec2(sin(clock*TAU),cos(clock*TAU));
	float cap=dot(d,axis);
	vec2 near_point=clamp(cap,-.24,r)*axis;
	return 1.-smoothstep(w-aa*.5,w+aa*.5,length(d-near_point));
}

void fragment(){
	vec3 seed=COLOR.rgb;
	float kind=material;
	vec2 plane=abs(side.y)>.64?local.xz:vec2(abs(side.x)>.67?local.z:local.x,local.y);
	float footprint=max(.0002,length(fwidth(plane)));
	float detail=1.-smoothstep(.016,.079,footprint);
	float night=1.-smoothstep(.0,.32,gas_sun.w);
	float relief=aggregate_relief(grain_map,plane*1.37+address);
	float spot=aggregate_relief(zinc,plane*.47+trim.xy*1.346);
	float burnish=clamp(.16+.31*(spot-.066)+.83*relief,.0,.6);
	float polished=0.;
	float gloss=.66;
	vec3 glow=vec3(.0);
	if(kind==2. || kind==5. || kind==6. || kind==7.) {
		float oxidation=smoothstep(.011,.23,spot+.22*relief);
		seed=mix(seed,vec3(.49,.213,.092),oxidation*(kind==5.?.54:.11));
		polished=.68*(1.-burnish);
		gloss=clamp(.28+burnish-.21*relief,.145,.68);
		if(kind==7. || kind==6.){
			float groove=fract((kind==7.?plane.y:plane.x)*18.);
			float slat=smoothstep(.13,.21,groove)*(1.-smoothstep(.8,.93,groove));
			seed*=mix(.83,.38+.69*slat,detail);
		}
	}else if(kind==3.){
		float temp=fract(address*14.3);
		seed=mix(seed,mix(trim,vec3(.89,.91,1.),.63),step(.585,temp));
		glow=art_color(seed)*mix(.15,1.76,night)*(.58+.75*address);
		gloss=.24;
	}else if(kind==4.){
		seed=mix(seed,trim,.63);
		gloss=.51;
	}else if(kind==8.){
		seed=mix(seed,trim,fract(address*13.61)*.53);
	}else if(kind==9.){
		seed*=.73+.64*fract(address*6.7+floor(local.x*17.)*.432);
		glow=art_color(seed)*.18*night;
	}else if(kind==10. && side.z>.5){
		vec2 q=local.xy-vec2(-.156,.356);
		float r=length(q);
		float a=atan(q.y,q.x)+address*38.+r*3.06;
		float blade=.41+.59*smoothstep(-.51,.61,sin(a*5.));
		float duct=1.-smoothstep(.217-footprint,.224+footprint,r);
		float ring=1.-smoothstep(.0,.01+footprint,abs(r-.238));
		float ribs=1.-smoothstep(.045,.11+footprint*9.,abs(fract(r*39.)-.5));
		float grille=clamp((ribs+.74*smoothstep(.77,1.,sin(10.*a-r*30.)))*detail,0.,1.);
		seed=mix(seed,vec3(.12,.14,.19)*blade+grille*.265,duct);
		seed+=.43*ring+.21*(1.-smoothstep(.018,.044+footprint,r));
		gloss=.43;
		polished=.29;
	}else if(kind==11.){
		float dye=fract(address*5.4);
		seed=mix(vec3(.11,.69,.74),vec3(.92,.33,.164),smoothstep(.21,.59,dye));
		if(dye>.67)seed=mix(vec3(.96,.94,.77),vec3(1.,.51,.08),(dye-.67)*3.);
		vec2 coord=local.xy*vec2(71.,70.);
		float thread=sin(coord.x*PI)*sin(coord.y*PI);
		float hem=abs(abs(local.y-.726)-.063);
		float piping=1.-smoothstep(.005,.012+footprint,hem);
		float stripe=1.-smoothstep(.02,.038+footprint,abs(fract((local.x+.26*dye)*2.3)-.5));
		seed=mix(seed,vec3(.97,.93,.85),.63*piping+stripe*.36*step(.39,dye));
		seed*=1.+(sin(plane.x*73.)*.129+.103*thread)*detail;
		glow=art_color(seed)*.08*night;
	}else if(kind==12.){
		seed*=1.+aggregate_relief(zinc,plane*vec2(1.34,.12));
	}else if(kind==13.){
		vec3 bounce=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float t=clamp(bounce.y*.58+.43,.0,1.);
		vec3 color=art_color(mix(gas_horizon,gas_sky,t));
		seed=mix(seed,trim,.22);
		float opacity=smoothstep(.04,1.,abs(dot(NORMAL,VIEW)));
		vec3 normal=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
		vec3 skyline=opposite_windows(pos_m,bounce,normal,footprint*.87+.01);
		glow=color*(.29+.28*night)*(1.-opacity*.73)+skyline*(.14+.61*night);
		relief*=.04;
		spot*=.03;
		polished=.34;
		gloss=.19;
	}else if(kind==14.){
		float phase=fract(TIME*.56+address);
		glow=art_color(seed)*night*(.32+1.64*(1.-smoothstep(.02,.19,phase)));
	}
	if(kind==15.) {
		float key=fract(address*39.34);
		seed=mix(vec3(1.,.16,.45),vec3(1.,.81,.22),key);
		if(key>.82)seed=vec3(.94,.87,.83);
		glow=art_color(seed)*.32*night;
	}
	if(kind==16.) {
		float stave=(atan(local.z,local.x)/TAU+.5)*46.;
		float age=fract(floor(stave)*.2893+address*13.);
		float cut=1.-smoothstep(.011,.051+footprint*3.,abs(fract(stave)-.5));
		float stain=aggregate_relief(zinc,vec2(stave*.31,local.y*.29));
		seed*=clamp(.69+.36*age-.55*cut*detail+.72*stain,.17,1.47);
		seed=mix(seed,vec3(.34,.35,.331),address*.41);
		seed*=.63+.37*smoothstep(0.,.88,5.42-local.y);
		gloss=.74;
	}else if(kind==17. && abs(side.y)<.33){
		vec2 p=vec2(side.z*local.x-side.x*local.z,local.y-2.817);
		float r=length(p);
		float a=atan(p.x,p.y)/TAU;
		float tick=.5-abs(fract(a*60.)-.5);
		float nums=.5-abs(fract(a*12.)-.5);
		float m=1.-smoothstep(.041,.071+footprint*4.,tick);
		float h=1.-smoothstep(.016,.027+footprint,nums);
		float marks=max(smoothstep(1.513,1.536,r)*m*detail,smoothstep(1.243,1.267,r)*h);
		float rim=1.-smoothstep(.029,.044+footprint,abs(r-1.585));
		float dial=1.-smoothstep(1.684-footprint,1.684+footprint,r);
		float clock=TIME/300.+.85;
		float needle=max(hand(p,clock,1.39,.043,footprint),hand(p,clock/12.,.973,.078,footprint));
		float pivot=1.-smoothstep(.109,.122+footprint,r);
		float ink=max(max(marks,rim),max(needle,pivot));
		float lip=smoothstep(1.721-footprint,1.721+footprint,r)*(1.-smoothstep(1.896,1.919+footprint,r));
		seed=mix(seed,vec3(.29,.211,.143),lip);
		vec3 cream=vec3(1.,.872,.592);
		seed=mix(seed,mix(cream,vec3(.088,.09,.147),ink),dial);
		glow=art_color(cream)*dial*(1.-ink*.97)*night*(.58+.46*smoothstep(1.,1.55,r));
		gloss=.4;
	}else if(kind==18.){
		float facet=atan(local.z,local.x)/TAU*16.;
		float ridge=.5-abs(fract(facet)-.5);
		float seam=1.-smoothstep(.016,.036+footprint,ridge);
		float wash=smoothstep(1.6,2.1,local.y);
		float accent=fract(address*6.73);
		vec3 hue=mix(vec3(.338,.77,1.),vec3(1.,.51,.247),accent);
		if(accent>.83)hue=vec3(.22,.91,.77);
		float belt=.32+.58*pow(abs(cos(local.y*1.41-.24)),2.);
		glow=art_color(hue)*night*(.65+.45*wash)*belt*(1.-seam);
		seed=mix(seed,hue,.51);
		polished=.67;
		gloss=.23;
	}
	if(kind==20.){
		// Rolled metal with oxide bloom in the horizontal recesses.
		float lip=fract(local.y*11.51+.01*relief);
		float bevel=smoothstep(.0,.18,lip)-smoothstep(.84,.99,lip);
		float crease=mix(.83,.48+.39*bevel+.14*lip,detail);
		seed=mix(seed,trim,.61)*crease;
		float rust=smoothstep(.12,.29,spot-.16*local.y+.19*relief);
		seed=mix(seed,vec3(.497,.243,.118),rust*.71);
		polished=.46;
		gloss=.52+.32*rust;
		glow=art_color(seed)*night*.24*pow(clamp(local.y*.391,.0,1.),4.);
	}else if(kind==21.){
		seed=mix(seed,trim,.48)*(.86+.54*spot);
	}else if(kind==22.){
		// Three framed screen prints per gallery, drawn in local space.
		float id=floor((local.x+1.2775)/2.555);
		vec2 t=vec2(local.x-id*2.555,local.y-1.467);
		float rnd=fract(id*.2871+address*2.163);
		vec3 paper=vec3(.974,.866,.695);
		vec3 navy=vec3(.069,.139,.227);
		vec3 mango=mix(vec3(.94,.514,.107),vec3(.883,.151,.255),rnd);
		vec3 lagoon=mix(vec3(.023,.599,.629),vec3(.283,.155,.439),rnd);
		float aa=min(.07,.001+footprint);
		float sun=length(t-vec2(rnd*.48-.221,.31));
		seed=mix(paper,mango,1.-smoothstep(.366-aa,.366+aa,sun));
		for(int i=0;i<4;i++){
			float k=float(i);
			float crest=t.y+.095+k*.164+.098*sin(t.x*4.+rnd*19.+k*.693);
			vec3 band=i==0?lagoon:(i==1?paper:(i==2?mango:navy));
			seed=mix(seed,band,1.-smoothstep(-aa,aa,crest));
		}
		if(rnd>.64){
			// Elevated line crossing a sunset.
			float train=abs(t.y+.023);
			float window=step(.188,train)+step(.098,abs(mod(t.x+.16,.32)-.16));
			if(train<.133)seed=window>.5 || train>.078 ? navy : mix(mango,paper,.42);
			if(abs(t.y+.199)<.038 || (t.y<-.203 && abs(abs(t.x)-.358)<.031))seed=navy;
		}else if(rnd<.335){
			// Ring of lights on the Midway.
			vec2 q=t-vec2(.0,.194);
			float a=atan(q.y,q.x+.0001);
			float r=length(q);
			float spoke=1.-smoothstep(.02,.041+aa,abs(fract(12.*a/TAU)-.5));
			float hoop=1.-smoothstep(.014,.027+aa,abs(r-.419));
			float leg=step(q.y,.0)*(1.-smoothstep(.017,.03+aa,abs(abs(q.x)+.356*q.y)));
			float pod=step(.41,r)*step(r,.524)*step(.38,abs(fract(12.*a/TAU)));
			seed=mix(seed,navy,max(leg,max(hoop,spoke*step(r,.419))));
			seed=mix(seed,lagoon,pod);
		}
		float border=max(abs(t.x)-.598,abs(t.y)-.796);
		seed=mix(seed,navy,smoothstep(-aa,aa,border));
		glow=art_color(seed)*(.18+.59*night)*(.87+.28*t.y);
		gloss=.49;
	}else if(kind==23.){
		float edge=fract((local.y-.8*local.x)*3.74);
		seed=mix(vec3(.086,.095,.136),vec3(.995,.655,.035),mix(.5,smoothstep(.44,.48,edge)-smoothstep(.93,1.,edge),detail));
	}else if(kind==24.){
		float heat=fract(address*5.32+floor(local.x*1.32)*.77);
		vec3 color=mix(vec3(1.,.623,.264),vec3(.49,.812,1.),heat);
		float fresnel=1.-abs(dot(NORMAL,VIEW));
		seed=mix(vec3(.149,.209,.272),color,.16+fresnel*.36);
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		glow=opposite_windows(pos_m,ray,mat3(INV_VIEW_MATRIX)*NORMAL,.028+footprint)*(.21+.54*night);
		glow+=art_color(color)*night*(.071+.68*step(.51,heat))*smoothstep(.0,2.4,local.y);
		gloss=.22;
		polished=.51;
	}
	vec3 c=art_color(seed);
	if(polished>.01&&kind!=24.)c=metal_finish(c,plane,.87,polished,detail,gloss);
	float haze=mix(.76,1.,smoothstep(.02,.47,abs(local.z)));
	float bounce=.052+.07*max(.0,-side.y);
	ALBEDO=c*max(.41,1.+(relief*.41+spot*.57))*haze;
	ROUGHNESS=clamp(gloss+relief*.14,.08,.99);
	EMISSION=glow+night*ALBEDO*bounce;
	if(gas_city_power.x>.5)EMISSION*=mix(.018,1.24,max(lamp_supply(pos_m.xz),city_supply(pos_m)));
	METALLIC=polished;
}
