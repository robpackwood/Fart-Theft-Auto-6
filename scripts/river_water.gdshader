shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/river_channel.gdshaderinc"
#include "res://scripts/surface_wake.gdshaderinc"

uniform bool storm = false;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D caustics : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D breakup : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D shoal : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D ripples : repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 world;
varying vec2 swell;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float a=dot(world.xz,vec2(.69,1.35))-TIME*1.94;
	float b=dot(world.xz,vec2(-1.18,1.07))-TIME*1.58;
	float factor=(storm?1.52:1.0)*smoothstep(0.0,3.0,river_bank(world.xz))*(1.0-smoothstep(610.0,633.0,abs(world.z)));
	float rise=(sin(a)*.038+.023*sin(b))*factor;
	swell=(cos(a)*vec2(.026,.051)+cos(b)*vec2(-.027,.025))*factor;
	rise+=rip_height(world.xz);
	world.y+=rise;
	VERTEX.y+=rise;
}

float drops(vec2 p){
	vec2 k=floor(p);
	float seed=room_lottery(k);
	vec2 center=vec2(seed,room_lottery(k.yx+63.3))*.47+.26;
	vec2 diff=fract(p)-center;
	float age=fract(TIME*1.76+seed*44.1);
	float r=length(diff);
	return cos((r-age*.29)*81.0)*(1.0-age)*exp(-abs(r-age*.29)*29.0);
}

void fragment(){
	vec2 p=world.xz;
	float bank=max(0.0,river_bank(p));
	float depth=smoothstep(.0,5.6,bank);
	float gap=bridge_edge(p);
	float flow=TIME*(.31+.56*depth);
	vec2 drift=vec2(.16*sin(p.y*.16-TIME*.61),-flow);
	vec3 view=normalize(CAMERA_POSITION_WORLD-world);
	float distance_m=length(CAMERA_POSITION_WORLD-world);
	float near=1.0-smoothstep(27.,114.,distance_m);
	vec2 field=texture(ripples,(p+drift)*vec2(.091,.16)).rg-.5;
	vec2 chops=texture(ripples,(p.yx-drift.yx*.52+p.y*.025)*vec2(.42,.31)).gr-.5;
	vec2 capillary=texture(ripples,(p+drift*1.24)*vec2(.93,1.3)).rg-.5;
	float bank_wave=.4*sin(p.y*.48+TIME)+.5*sin(p.y*.19-TIME*1.1);
	vec2 slope=-swell+field*.29+chops*.16+capillary*.088*near;
	float ring=0.0;
	if (storm && near>.0){
		ring=drops(p*1.53)+drops(p*1.85+17.3);
		slope=slope*1.46+vec2(ring*.17,ring*.09);
	}
	float bubbles=texture(ripples,(p+drift)*.21).b;
	vec3 wake=broken_water(p,bubbles*1.8);
	slope+=wake.xy;
	vec3 n=normalize(vec3(slope.x,1.0,slope.y));
	vec3 ray=reflect(-view,n);
	float fresnel=.08+.91*pow(1.0-max(0.0,dot(n,view)),3.65);
	float day=gas_sun.w;
	vec3 reflection=art_color(mix(gas_horizon,gas_sky,smoothstep(0.0,.6,ray.y)))+reflected_strike(ray,.19);
	if(gas_rt && distance_m<190.0){
		vec3 bounce=trace_city(world+vec3(.0,.067,.0),ray,.19);
		reflection=mix(reflection,bounce,1.0-smoothstep(120.0,190.0,distance_m));
	}
	// Intersect the reflected ray with the undersides of the crossing
	// slabs. Low grazing rays also see the nearest retaining wall.
	float hit=max(0.0,-.46-world.y)/max(ray.y,.01);
	vec2 deck=p+hit*ray.xz;
	float occluder=1.0-smoothstep(-.26,.26,bridge_edge(deck));
	occluder*=smoothstep(-.2,.3,river_bank(deck))*(1.0-smoothstep(78.,120.,hit));
	float wall=1.0-smoothstep(-.1,1.,bank-max(0.0,sign(p.x-river_mid(p.y))*ray.x)*hit);
	reflection=mix(reflection,art_color(vec3(.13,.22,.255))*(.35+.65*day),max(occluder,wall)*.93);
	reflection=mirror_car(world,ray,reflection,day);
	float shade=.36+.64*smoothstep(-.9,3.2,gap+world.y*gas_sun.z);
	float silt=texture(ripples,(p+drift*.18)*.039).g;
	vec3 river=mix(vec3(.12,.51,.51),vec3(.021,.228,.305),.09+.74*depth+.15*silt);
	river=mix(river,vec3(.08,.63,.62),.75*smoothstep(602.,645.,abs(p.y)));
	vec3 under=art_color(river)*(.14+.86*day)*(.85+.2*field.g+.2*chops.r);
	float glitter=pow(max(0.0,dot(ray,gas_sun.xyz)),396.);
	glitter+=.15*pow(max(0.0,dot(ray,gas_sun.xyz)),45.);
	float caustic=pow(clamp(.38+field.x-chops.y+.53*capillary.y,.0,1.),5.);
	if(near>.0 && depth<.925){
		vec3 glint=texture(shoal,p*.197+swell*.46+field.xy*.062).rgb;
		caustic+=near*(glint.r*.574+glint.g*.231);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 pool=texture(caustics,(p+drift*.19)*.21+field.xy*.26).rgb;
		caustic+=near*(.37*pool.r+.12*pool.b);
#endif
	}
	vec3 surface=mix(under,reflection,clamp(fresnel+.23,.0,.89));
	surface+=art_color(vec3(.18,.75,.65))*.18*caustic*day*(1.0-depth);
	surface*=shade*(.74+.26*smoothstep(.06,1.7,bank));
	surface+=vec3(1.,.84,.56)*glitter*2.7*shade*day;
	// Warm repeated quay lights and bridge lamps reflected after dusk.
	float lamps=pow(max(0.,cos((p.y+.56*field.x+1.2*chops.y)*.523599)),12.);
	float across=pow(max(0.,cos((p.x+1.2*field.x)*1.42)),11.);
	float glints=(.34+chops.x+field.r)*clamp(1.0-day*1.64,.0,1.);
	surface+=art_color(vec3(1.,.61,.21))*max(0.,glints)*(lamps*exp(-bank*.24)+across*exp(-abs(gap)*.15));
	float froth=(1.-smoothstep(.0,.13,abs(bank-.34-.21*bank_wave-.48*field.r)))*.32;
	froth+=.25*(1.-smoothstep(.06,.42,bank+.4*field.g))+.31*max(.0,ring);
	froth*=clamp(.95+1.9*capillary.g+chops.r,.0,1.0);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 foam_cells=texture(breakup,(p+drift*.31)*vec2(.8,.39)+chops*.105).rgb;
	froth*=1.+near*(.56*foam_cells.r-.41*foam_cells.g+.69*(foam_cells.b-.58));
#endif
	float estuary=smoothstep(617.,643.,abs(p.y)+1.8*field.y);
	vec3 saltwater=art_color(vec3(.068,.72,.68))*(.25+.69*day)*(.96+.08*field.g);
	surface=mix(surface,saltwater+reflection*.15,estuary);
	surface=mix(surface,art_color(vec3(.78,.95,.99))*(.26+.74*day),wake.z);
	ALBEDO=surface+vec3(.74,.96,1.)*froth*(.27+.73*day);
}
