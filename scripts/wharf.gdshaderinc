// Local metres on the North Pier apron. R is brushed relief, G is eroded
// paint and exposed gravel, B is the low frequency mineral film.
uniform sampler2D wharf : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float berth;
uniform vec4 apron = vec4(10.9125,19.05,-103.3875,14.54);
uniform vec4 crawler = vec4(.0,.0,.0,-1.);
uniform vec2 suspension;
uniform vec2 supply[3];
float dock_rule(float distance_m,float radius,float px){
	return 1.-smoothstep(radius-px,radius+px,abs(distance_m));
}

vec3 truck_beams(vec2 p,float night){
	vec2 offset=p-crawler.xy;
	float along=dot(offset,crawler.zw);
	float crossway=abs(dot(offset,vec2(-crawler.w,crawler.z)));
	float height=suspension.x;
	float reach=along-1.69;
	float width=.51+.217*max(.0,reach);
	float range=max(.0,reach-.54*height);
	float hot=smoothstep(.51,2.87+height,reach)*(1.-smoothstep(3.37,15.84,range));
	float lobe=1.-smoothstep(.21*width,1.66*width,abs(crossway-1.03));
	vec2 rear=vec2(crossway-1.2,along+2.948)/vec2(.86,1.214);
	float tail=pow(max(.0,1.-dot(rear,rear)),1.67)*(.57+1.94*suspension.y);
	vec3 emission=art_color(vec3(1.,.873,.62))*lobe*hot*1.44+vec3(1.,.037,.007)*tail;
	return emission*(.045+night)/(1.+height*.917);
}

void wharf_surface(vec2 p, vec3 dye, float rain, float night, out vec3 finish, out float rough,
		out vec2 grain_slope, out vec3 glow){
	vec2 tc=p*.281;
	vec3 stone=texture(deck,tc).rgb;
	vec3 brush=texture(wharf,p*.238).rgb;
	vec3 runoff=texture(wharf,p*.067+vec2(.64,.26)).rgb;
	float px=clamp(length(fwidth(p))*.541,.0001,.276);
	float film=.683*runoff.b+.317*brush.b;
	float damp=smoothstep(.382,.776,film);
	float wet=rain*(.4+.6*smoothstep(.367,.601,film));
	// Worn white lane stripes replace the raised, coplanar strip mesh.
	float ax=abs(p.x);
	float gap=abs(mod(p.y-8.+2.115,4.23)-2.115);
	float dash=dock_rule(gap,1.266,px)*dock_rule(ax-7.9,.091,px);
	float stripe=max(dash,dock_rule(ax-(berth-2.221),.093,px));
	// A loading box for each freight unit and a narrow no-parking zone.
	float bay=abs(mod(p.y+10.5,21.)-10.5);
	float load=1.-smoothstep(87.,91.,-p.y);
	vec2 rim=abs(vec2(ax-berth,bay))-vec2(1.78,4.49);
	float edges=dock_rule(max(rim.x,rim.y),.062,px)*load;
	float hatch=abs(mod(p.y+ax+.618,1.236)-.618);
	float diagonal=dock_rule(hatch,.139,px)*dock_rule(ax-(berth-3.676),.961,px)*load;
	float yellow=max(edges,diagonal);
	// Wrap a shallow bevel and a chipped joint around each old slab.
	vec2 pitch=vec2(5.42,5.51);
	vec2 cuts=abs(mod(p-vec2(.0,9.5),pitch)-pitch*.5);
	float join=min(cuts.x,cuts.y);
	float seam=dock_rule(join,.014+.016*brush.g,px);
	float lip=dock_rule(join,.044+.039*brush.g,px);
	float variation=fract(dot(floor((p-vec2(0.,9.5))/pitch+.5),vec2(.31,.179)));
	float loss=.04+.639*brush.g+.257*runoff.g+.199*lip;
	float track=1.-smoothstep(.23,.47,abs(ax-1.354));
	float scuff=track*(.031+.15*runoff.g);
	float dirt=(brush.r-.454)*.41-.084*brush.g;
	vec3 base=mix(dye,stone,.762)*(.926+variation*.123+dirt-scuff-.212*damp);
	base=mix(base,art_color(vec3(.847,.819,.718)),stripe*clamp(.922-loss,.0,1.));
	base=mix(base,art_color(vec3(.866,.596,.176)),yellow*clamp(.852-loss,.0,1.));
	float contact=length(max(abs(vec2(ax-berth,bay))-vec2(1.527,3.984),vec2(.0)));
	float occlusion=(1.-smoothstep(.0,.557,contact))*load;
	float foot=smoothstep(16.83,17.95,ax);
	float nearest=64.;
	for(int i=0;i<3;i++){
		vec2 offset=p-supply[i];
		nearest=min(nearest,dot(offset,offset));
	}
	float d=sqrt(nearest);
	float tin=1.-smoothstep(.871,1.212,d);
	finish=base*(1.-.58*tin)*(1.-.315*wet)*(1.-.56*occlusion-.275*foot);
	finish*=1.-.591*seam+.085*lip;
	rough=clamp(.804-.226*damp-.52*wet+.128*seam-dirt*.29,.109,.932);
	float level=.0022*brush.r-.0057*seam+.0016*lip;
	vec2 a=dFdx(p),b=dFdy(p);
	float det=a.x*b.y-a.y*b.x;
	vec2 slope=(vec2(b.y,-b.x)*dFdx(level)+vec2(-a.y,a.x)*dFdy(level))*sign(det)/max(.000001,abs(det));
	grain_slope=(texture(grain,tc).rg*2.-1.)*(.626-.42*wet);
	grain_slope-=slope*inversesqrt(1.+dot(slope,slope)*2.)*(1.-smoothstep(.01,.06,px));

	float light_z=clamp(apron.x+round((p.y-apron.x)/apron.y)*apron.y,apron.z,apron.x);
	vec2 span=vec2(ax-apron.w,p.y-light_z)/vec2(7.4,9.19);
	float pool=pow(max(.0,1.-dot(span,span)),2.);
	vec3 fixture=art_color(vec3(1.,.848,.573))*night*pool*1.62;
	float halo=1.-smoothstep(.01,.641,abs(d-2.94));
	glow=finish*(.042+fixture+truck_beams(p,night)+vec3(.654,.802,.024)*night*halo*halo);
}
