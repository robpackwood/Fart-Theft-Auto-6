shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/river_channel.gdshaderinc"
#include "res://scripts/surface_wake.gdshaderinc"
#include "res://scripts/swell.gdshaderinc"
#include "res://scripts/harbor_wake.gdshaderinc"
uniform bool storm=false;

uniform sampler2D water_detail: repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 world;
varying vec2 sea_slope;
varying float steepness;
varying float surf;
varying float breaker;

void vertex(){
	vec2 p=VERTEX.xz;
	float depth=UV.y;
	float swell=smoothstep(-2.,39.,depth);
	float rough=offshore_gain();
	float range=length(p-CAMERA_POSITION_WORLD.xz);
	float fade=1.-smoothstep(90.,310.,range);
	vec2 orbit;
	float crest;
	vec3 field=offshore_swell(p,TIME,swell*rough,fade,orbit,crest);
	sea_slope=field.xy;
	float elevation=field.z;
	p+=orbit;
	// Each train turns towards the local beach normal in the shallows.
	float bend=1.13*sin(VERTEX.x*.071+VERTEX.z*.089)+.52*sin(VERTEX.x*.13-VERTEX.z*.22);
	float phase_b=depth*.747+TIME*2.74+bend+.56*sin(depth*.26+TIME*.89+p.y*.146+p.x*.112);
	float set=.55+.45*sin(TIME*.64+VERTEX.x*.038+VERTEX.z*.051);
	float shoal=smoothstep(-1.,5.,depth)*(1.-smoothstep(12.,45.,depth))*rough;
	float roll=sin(phase_b)-.195*cos(2.*phase_b);
	steepness=crest;
	breaker=roll*shoal*(.62+.38*set);
	elevation+=.27*breaker;
	// Use the local gradient of the precomputed coast distance rather
	// than mixing the east and west sides of the island at the seam.
	vec2 outward=normalize(VERTEX.xz*vec2(.64,1.));
	sea_slope+=outward*.202*(cos(phase_b)+.39*sin(2.*phase_b))*shoal*(.62+.38*set);
	surf=depth+1.06+.92*sin(TIME*1.41+bend*.59)+.33*cos(TIME*2.1+p.y*.47);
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
	vec2 sheet=vec2(-.37,.64)*TIME;
	vec4 waves=texture(water_detail,(p+sheet)*.046);
	vec4 detail=texture(water_detail,(p.yx+.29*sheet.yx)*vec2(.142,.19)+waves.xy*.012);
	vec4 micro=texture(water_detail,(p-sheet*.27)*.395+.02*detail.rg);
	float froth=.77*detail.b+.63*micro.b+.28*waves.b;
	float line=surf+(.5-waves.a)*.64+.3*(detail.a-.5);
	
	float coastal=smoothstep(-.3,6.,depth);
	float deep=smoothstep(.0,64.,depth+4.*waves.a);
	vec3 wake=broken_water(p,froth);
	float shade=0.;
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
		vec3 surface_field=offshore_swell(p,TIME,offshore_gain(),high,drift,crest);
		slope=mix(slope,surface_field.xy,blend);
		peak=mix(peak,crest,blend);
	}
	slope*=offshore;
	slope+=((waves.xy-.5)*.236+(detail.yx-.5)*.152+(micro.rg-.5)*.093*near_mask)*(.52+.48*coastal)*(1.+stormy*.57);
	slope*=.17+.83*offshore;
	slope+=wake.xy;
	// Short travelling rain rings interrupt the sun track during storms.
	float drops=0.;
	if(storm && dist<56.){
		vec2 q=p*1.92;
		float seed=room_lottery(floor(q));
		float t=fract(TIME*1.93+17.57*seed);
		vec2 radial=fract(q)-vec2(.25+seed*.5,.28+fract(27.*seed)*.44);
		float along=length(radial)-t*.35;
		drops=step(1.-gas_front.y,fract(seed*31.84))*sin(along*82.)*(1.-t)*exp(-abs(along)*23.)*(1.-smoothstep(30.,56.,dist));
		slope+=radial*drops*1.7;
	}
	vec3 n=normalize(vec3(-slope.x,1.,-slope.y));
	vec3 ray=reflect(-view,n);
	float facing=clamp(dot(view,n),.0,1.);
	float fresnel=.042+.89*pow(1.-facing,4.5);
	vec3 sky=art_color(mix(gas_horizon,gas_sky,smoothstep(0.,.68,ray.y)));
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
	water+=art_color(vec3(.28,.82,.64))*hours*(1.-deep)*beams*.38*near_mask;
	vec3 shelf=art_color(vec3(.50,.519,.437)*(.78+.4*bank))*(.24+.76*hours);
	water=mix(shelf,water,smoothstep(-1.5,3.,line));
	water+=art_color(vec3(.09,.57,.5))*max(.0,breaker)*hours*.31;
	water=mix(water,art_color(vec3(.018,.073,.145))+water*.14,night);
	water*=1.-.64*shade;
	solar*=1.-surface;
	silver*=1.-surface;
	vec3 result=mix(water,sky,clamp(fresnel+.09+.13*stormy+.22*surface,0.,.96));
	result+=solar*sun_color*hours*(1.-.71*stormy);
	result+=vec3(.47,.7,1.)*silver*night*(1.-.69*stormy);
	// Patchy crest caps, trails of bubbles draining back into the next
	// breaker and a thin, broken lace where it meets the wet shoreline.
	float whiten=breaker+.44*(waves.a-.5)+.39*(detail.a-.5)+.29*(froth-.43);
	float cap=smoothstep(.48,1.04,whiten)*offshore;
	float whitecap=smoothstep(.18,.38,peak+.064*(detail.a-.5))*offshore;
	float wash=1.-smoothstep(.05,.78,line+.13*waves.a);
	float lace=(1.-smoothstep(.14,2.67,line))*smoothstep(.29,.8,froth);
	float fan=cap+whitecap+wash+.83*lace+max(0.,drops)*.44;
	float foam=clamp(fan*(.13+.74*froth+.55*waves.a)+wake.z*(.61+detail.a*.3+froth*.4),.0,1.);
	if(abs(p.x-138.)<19. && depth<11.)foam*=1.-.81*smoothstep(0.,4.,river_bank(p));
	vec3 cream=mix(vec3(.35,.49,.63),vec3(.945,.988,1.),smoothstep(.0,.55,hours));
	result=mix(result,art_color(cream)*(.84+.22*micro.a),foam);
	ALBEDO=max(result,vec3(.001));
}
