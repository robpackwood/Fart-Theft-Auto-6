shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/river_channel.gdshaderinc"
#include "res://scripts/surface_wake.gdshaderinc"
#include "res://scripts/swell.gdshaderinc"
#include "res://scripts/wind_sea.gdshaderinc"
#include "res://scripts/harbor_wake.gdshaderinc"
uniform bool storm=false;
// The moving wake is local to the job, with no cost in a street view.
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D caustics : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D breakup : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2DArray swash: repeat_enable,filter_linear_mipmap;
uniform sampler2D spindrift: repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D shoal : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool underwater=false;
uniform vec4 swimmer = vec4(0.);
uniform vec4 stroke = vec4(0.);
uniform vec4 exhaust = vec4(0.);
uniform vec4 pod_trails[3];
uniform vec4 tin_ring = vec4(0.);

uniform sampler2D water_detail: repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 world;
varying vec2 sea_slope;
varying float steepness;
varying float surf;
varying float breaker;
varying vec2 roller;

void vertex(){
	vec2 p=VERTEX.xz;
	float depth=UV.y;
	float swell=smoothstep(-2.,39.,depth);
	float rough=offshore_gain();
	float range=length(p-CAMERA_POSITION_WORLD.xz);
	float fade=1.-smoothstep(90.,310.,range);
	vec2 orbit;
	float crest;
	vec3 field=offshore_swell(p,tide_clock(TIME),swell*rough,fade,orbit,crest);
	sea_slope=field.xy;
	float elevation=field.z;
	p+=orbit;
	// Each train turns towards the local beach normal in the shallows.
	float bend=1.13*sin(VERTEX.x*.071+VERTEX.z*.089)+.52*sin(VERTEX.x*.13-VERTEX.z*.22);
	float phase_b=depth*.747+tide_clock(TIME)*2.74+bend+.56*sin(depth*.26+tide_clock(TIME)*.89+p.y*.146+p.x*.112);
	float set=.55+.45*sin(tide_clock(TIME)*.64+VERTEX.x*.038+VERTEX.z*.051);
	float shallow_band=smoothstep(-1.,5.,depth)*(1.-smoothstep(12.,45.,depth))*rough;
	float roll=sin(phase_b)-.195*cos(2.*phase_b);
	steepness=crest;
	roller=vec2(phase_b*.159154943-.07,shallow_band*(.62+.38*set));
	breaker=roll*shallow_band*(.62+.38*set);
	elevation+=.27*breaker;
	// Use the local gradient of the precomputed coast distance rather
	// than mixing the east and west sides of the island at the seam.
	vec2 outward=normalize(VERTEX.xz*vec2(.64,1.));
	sea_slope+=outward*.202*(cos(phase_b)+.39*sin(2.*phase_b))*shallow_band*(.62+.38*set);
	surf=depth+1.06+.92*sin(tide_clock(TIME)*1.41+bend*.59)+.33*cos(tide_clock(TIME)*2.1+p.y*.47);
	elevation+=rip_height(p);
	float runup=.034+.045*smoothstep(.0,2.,surf);
	float y=mix(runup,elevation-.09,smoothstep(.25,6.,depth));
	// Stay just above the wet sand on the last metre of swash.
	y=max(y,.014-.35*smoothstep(-.35,3.,depth));
	if(depth>3.) y=mix(y,elevation-.09,smoothstep(3.,7.,depth));
	world=vec3(p.x,y,p.y);
	VERTEX=world;
}

void fragment(){
	vec2 p=world.xz;
	float depth=UV.y;
	vec3 from_eye=world-CAMERA_POSITION_WORLD;
	float dist=length(from_eye);
	vec3 view=-from_eye/max(.01,dist);
	float near_mask=1.-smoothstep(24.,123.,dist);
	float hours=gas_sun.w;
	float night=1.-smoothstep(.01,.35,hours);
	float stormy=clamp(gas_front.y*.75+gas_air.z*.49-.151,0.,1.);
	float t_sea=tide_clock(TIME);
	vec2 sheet=vec2(-.37,.64)*t_sea;
	float resolved=1.-smoothstep(61.,154.,dist);
	vec4 chop=vec4(.0);
	if(resolved>.0)chop=wind_ripples(p,t_sea,dist,stormy)*resolved;
	vec4 waves=texture(water_detail,(p+sheet)*.046);
	vec4 detail=texture(water_detail,(p.yx+.29*sheet.yx)*vec2(.142,.19)+waves.xy*.012);
	vec4 micro=texture(water_detail,(p-sheet*.27)*.395+.02*detail.rg);
	float froth=.77*detail.b+.63*micro.b+.28*waves.b;
	vec3 fizz=vec3(.69,.5,.5);
	if(near_mask>.0){
		vec2 raft=p*.29+sheet*.042+vec2(.084,-.112)*(waves.xy-.5);
		fizz=texture(spindrift,raft).rgb;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 foam_cells=texture(breakup,raft.yx*vec2(1.64,1.84)+.058*micro.xy).rgb;
		fizz.x+=.34*(foam_cells.r-.17)-.29*(foam_cells.g-.1);
		fizz.y+=.64*(foam_cells.b-.5);
#endif
		froth*=1.+near_mask*(.534*(fizz.x-.724)+.691*(fizz.y-.502)+.199*(fizz.z-.498));
	}
	float line=surf+(.5-waves.a)*.64+.3*(detail.a-.5);
	
	float coastal=smoothstep(-.3,6.,depth);
	float deep=smoothstep(.0,64.,depth+4.*waves.a);
	vec3 wake=broken_water(p,froth);
	float shade=0.;
	float trail=.0;
	if(stroke.w>.0 && dist<77.){
		vec2 d=p-swimmer.xy;
		vec2 side=vec2(-swimmer.w,swimmer.z);
		float behind=-dot(d,swimmer.zw);
		float u=dot(d,side);
		float aft=max(.0,behind);
		float edge=abs(u)-(.285+.198*aft);
		float swirl=sin(8.*edge-3.86*tide_clock(TIME)+fizz.g*2.7);
		float wing=exp(-abs(edge)*3.6)*exp(-aft*.28)*smoothstep(-.72,.55,behind);
		float centre=exp(-abs(u)*1.89-aft*.316)*smoothstep(-.81,.27,behind);
		float shoulder=exp(-2.84*length(vec2(u-.45*cos(stroke.y),behind+.67)));
		float form=clamp(stroke.x*.21,.09,1.14);
		float splash=(wing*.552+centre*.312+shoulder*.562)*form*stroke.w;
		float fade=1.-smoothstep(.27,1.97,exhaust.z);
		float ring=length(p-exhaust.xy);
		float front=exp(-abs(ring-.62-exhaust.z*2.7)*4.06);
		trail=exhaust.w*fade*(.62*front+1.23*exp(-ring*1.29));
		trail+=stroke.z*centre;
		wake.xy+=side*sign(u)*swirl*splash*.491;
		wake.z+=(splash*(.213+fizz.g+fizz.x*.443)+trail)*(.55+.53*fizz.x);
		shade=.58*exp(-3.2*length(vec2(u,behind*.43)))*stroke.w;
		// Foam on the displaced ocean surface, tied to the swim clock.
		for(int i=0;i<3;i++){
			vec4 dolphin=pod_trails[i];
			if(dolphin.z<=0.)continue;
			vec2 delta=(p-dolphin.xy)/dolphin.w;
			float along=-dot(delta,swimmer.zw);
			float width=dot(delta,side);
			float crest=abs(width)-(.17+.153*max(.0,along));
			float strength=dolphin.z*smoothstep(-.78,.26,along)*(1.-smoothstep(.7,4.95,along));
			float white=exp(-8.7*abs(crest))*strength;
			wake.xy+=side*sign(width)*.32*white;
			wake.z+=white*(.17+froth*.54+.53*fizz.g);
			shade+=.27*strength*exp(-2.1*abs(width));
		}
		if(tin_ring.w>.0){
			vec2 offset=p-tin_ring.xy;
			float radial=length(offset);
			float ripple=cos(23.*radial-7.52*tide_clock(TIME)+tin_ring.z);
			float strength=(1.-smoothstep(.45,1.48,radial))*tin_ring.w;
			wake.xy+=.19*ripple*strength*offset/max(.12,radial);
			wake.z+=.21*max(.0,ripple)*strength*fizz.g;
		}
	}
	float launch_weight=shipping_range(skiff,CAMERA_POSITION_WORLD.xz);
	float ferry_weight=shipping_range(ferry,CAMERA_POSITION_WORLD.xz);
	if(launch_weight>0.){
		float shadow;
		wake+=bow_wave(p,skiff,false,froth,waves.a,shadow)*launch_weight;
		shade+=shadow*launch_weight;
	}
	if(ferry_weight>0.){
		float shadow;
		wake+=bow_wave(p,ferry,true,froth,waves.a,shadow)*ferry_weight;
		shade+=shadow*ferry_weight;
	}
	// Offshore rings can be hundreds of metres apart. Do not stretch
	// vertex normals across those triangles. Evaluate the long swells
	// in metres instead, filtering out waves smaller than a pixel.
	float footprint=max(length(dFdx(p)),length(dFdy(p)));
	if(line<.0 && depth<.0) discard;
	float offshore=(1.-smoothstep(200.,730.,dist))*(1.-smoothstep(4.,23.,footprint));
	vec2 slope=sea_slope;
	float peak=steepness;
	if(depth>26. && offshore>.001){
		float blend=smoothstep(26.,59.,depth);
		float high=(1.-smoothstep(1.2,5.,footprint))*(1.-smoothstep(90.,310.,dist));
		vec2 drift;
		float crest;
		vec3 surface_field=offshore_swell(p,tide_clock(TIME),offshore_gain(),high,drift,crest);
		slope=mix(slope,surface_field.xy,blend);
		peak=mix(peak,crest,blend);
	}
	slope*=offshore;
	vec2 short_waves=((waves.xy-.5)*.236+(detail.yx-.5)*.152+(micro.rg-.5)*.093*near_mask)*(1.+stormy*.57);
	slope+=(short_waves*(1.-resolved*.62)+chop.xy)*(.52+.48*coastal);
	peak+=chop.w*(.105+.137*stormy)+chop.z*.313;
	slope*=.17+.83*offshore;
	slope+=wake.xy;
	// Short travelling rain rings interrupt the sun track during storms.
	float drops=0.;
	if(storm && dist<56.){
		vec2 q=p*1.92;
		float seed=room_lottery(floor(q));
		float t=fract(tide_clock(TIME)*1.93+17.57*seed);
		vec2 radial=fract(q)-vec2(.25+seed*.5,.28+fract(27.*seed)*.44);
		float along=length(radial)-t*.35;
		drops=step(1.-gas_front.y,fract(seed*31.84))*sin(along*82.)*(1.-t)*exp(-abs(along)*23.)*(1.-smoothstep(30.,56.,dist));
		slope+=radial*drops*1.7;
	}
	vec3 n=normalize(vec3(-slope.x,1.,-slope.y));
	vec3 ray=reflect(-view,n);
	float facing=clamp(dot(view,n),.0,1.);
	float fresnel=.042+.89*pow(1.-facing,4.5);
	vec3 sky=art_color(mix(gas_horizon,gas_sky,smoothstep(0.,.68,ray.y)))+reflected_strike(ray,.172);
	if(gas_rt && depth<155. && dist<292. && dot(ray.xz,p)<0.){
		// Reflect the skyline regardless of which towers are on screen.
		vec3 hit=trace_city(vec3(p.x,max(.18,world.y+.12),p.y),ray,.172);
		sky=mix(sky,hit,1.-smoothstep(193.,292.,dist));
	}
	float surface=0.;
	if(launch_weight>0.){
		vec4 image=boat_mirror(world,ray,skiff,false,skiff_paint,hours);
		surface=image.a*launch_weight;
		sky=mix(sky,image.rgb,surface);
	}
	if(ferry_weight>0.){
		vec4 image=boat_mirror(world,ray,ferry,true,ferry_paint,hours);
		surface=max(surface,image.a*ferry_weight);
		sky=mix(sky,image.rgb,image.a*ferry_weight);
	}
	sky=mirror_car(world,ray,sky,hours);
	vec3 sun_color=mix(vec3(1.,.52,.23),vec3(1.,.942,.809),smoothstep(.07,.45,gas_sun.y));
	float shine=max(0.,dot(ray,gas_sun.xyz));
	float solar=pow(shine,515.)*2.7+pow(shine,58.)*.29+pow(shine,12.)*.083;
	vec3 moon_dir=normalize(vec3(-.44,.31,-.84));
	float moon_fit=max(0.,dot(ray,moon_dir));
	float silver=.68*pow(moon_fit,335.)+.11*pow(moon_fit,32.);
	// Shallow blue-green water with sand bars and refracted sunlight.
	float bank=texture(water_detail,p*.013+slope*.024).a;
	vec3 hue=mix(vec3(.072,.678,.657),vec3(.014,.14,.262),clamp(deep+.22*(bank-.5),0.,1.));
	float beams=pow(clamp(.5+abs(detail.a-waves.a)*.66+.16*micro.a,0.,1.),6.);
	float glow=(.35+.65*max(0.,dot(gas_sun.xyz,n)))*(.38+hours*.62);
	vec3 water=art_color(hue)*glow;
	if(deep<.923 && near_mask>.001){
		vec2 uv=p*.14+.041*waves.xy+slope*.048;
		vec3 sand=texture(shoal,uv).rgb;
		float line_light=texture(shoal,uv.yx*.754+vec2(.12,.27)+sheet*.013).r;
		float light=2.41*sand.x*line_light+.22*line_light;
		beams+=.63*light+.244*(sand.g-.48);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 focus=texture(caustics,uv*1.26+sheet*.026+slope*.15).rgb;
		beams+=.39*focus.x*(.26+line_light)+.053*focus.b;
#endif
	}
	water+=art_color(vec3(.28,.82,.64))*hours*(1.-deep)*beams*.38*near_mask;
	vec3 shelf=art_color(vec3(.50,.519,.437)*(.78+.4*bank))*(.24+.76*hours);
	water=mix(shelf,water,smoothstep(-1.5,3.,line));
	water+=art_color(vec3(.09,.57,.5))*max(.0,breaker+.53*chop.w)*hours*.31;
	water=mix(water,art_color(vec3(.018,.073,.145))+water*.14,night);
	water*=1.-.64*shade;
	solar*=1.-surface;
	silver*=1.-surface;
	vec3 result=mix(water,sky,clamp(fresnel+.09+.13*stormy+.22*surface,0.,.96));
	result+=solar*sun_color*hours*(1.-.71*stormy);
	result+=vec3(.47,.7,1.)*silver*night*(1.-.69*stormy);
	// Patchy crest caps, trails of bubbles draining back into the next
	// breaker and a thin, broken lace where it meets the wet shoreline.
	// 168 alongshore periods close at the mesh seam. Change stretches
	// between the depleted tail of one crest and the lip of the next.
	float cap=.0;
	if(depth<46. && dist<730.){
		float front=roller.x+.089*(waves.a-.5)+.044*(detail.a-.5)+.012*(micro.a-.5)+.36*chop.z;
		float shift=front-sin(front*6.283185)*.159154943;
		vec2 place=vec2(UV.x*(168./3840.)+.228*shift-t_sea*.012+.04*(detail.a-.5),front);
		float cycle=t_sea*(2.74*32./6.283185);
		float first=mod(floor(cycle),96.);
		vec4 suds=mix(texture(swash,vec3(place,first)),texture(swash,vec3(place,mod(first+1.,96.))),fract(cycle));
		float bubbles=clamp(.87*froth+.46*fizz.x+.42*waves.a+.39*chop.w,.0,1.56);
		float lip=smoothstep(.095,.74,suds.r*(.37+.69*bubbles))*(.33+.61*suds.a);
		float threads=smoothstep(.184,.76,suds.g*(.11+bubbles)+suds.b*.32);
		float reach=smoothstep(.15,1.08,roller.y);
		cap=(lip+(.47+.16*suds.a)*threads)*reach*offshore;
		// Aerated water hanging in the trough after the lip collapses.
		result+=art_color(vec3(.34,.595,.56))*suds.g*(1.-suds.r)*reach*(.14+.7*hours);
	}
	float whitecap=smoothstep(.18,.38,peak+.064*(detail.a-.5))*offshore;
	float wash=1.-smoothstep(.05,.5+.36*fizz.x,line+.13*waves.a);
	float lace=(1.-smoothstep(.14,2.67,line))*smoothstep(.29,.8,froth);
	float fan=whitecap+wash+.73*lace+max(0.,drops)*.44;
	float foam=clamp(cap+fan*(.13+.74*froth+.55*waves.a)+wake.z*(.61+detail.a*.3+froth*.4),.0,1.);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// Blending in display colour loses much of the thin aerated wake.
	// Match its coverage in linear light before mixing into the sea.
	foam=mix(foam,sqrt(foam),smoothstep(.01,.29,wake.z));
#endif
	if(abs(p.x-138.)<19. && depth<11.)foam*=1.-.81*smoothstep(0.,4.,river_bank(p));
	vec3 cream=mix(vec3(.35,.49,.63),vec3(.945,.988,1.),smoothstep(.0,.55,hours));
	cream=mix(cream,vec3(.73,.973,.364),min(.77,trail));
	result=mix(result,art_color(cream)*(.788+.23*micro.a+.123*fizz.z),foam);
	if(underwater){
		// Snell's window: see the sky overhead, grazing angles show
		// the reflection of the water column and the passing wake.
		vec3 through=-view;
		float angle=dot(through,n);
		float opening=smoothstep(.601,.736,angle);
		vec2 address=p*.147+vec2(.0,.041)*tide_clock(TIME);
		vec3 focus=texture(shoal,address+waves.yx*.053+slope*.082).rgb;
		float sun=pow(max(.0,dot(through,normalize(vec3(gas_sun.xz,max(.32,gas_sun.y)).xzy))),32.);
		float extinction=1.-exp(-.069*dist);
		vec3 shade_blue=vec3(.007,.114,.146);
		vec3 film=mix(shade_blue,vec3(.251,.681,.694),opening*.75);
		film+=vec3(.038,.296,.315)*focus.x*(.32+opening)+vec3(.38,.429,.412)*foam;
		film+=vec3(1.,.886,.647)*sun*opening*1.35;
		result=mix(film,shade_blue,extinction);
	}
	ALBEDO=max(result,vec3(.001));
}
