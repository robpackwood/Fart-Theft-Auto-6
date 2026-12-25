// Wall time advances much faster than the actor's clock. Keep the
// hour and minute hands in sync with the HUD and the second hand
// moving at the actor's pace. Both clocks stop in a photograph.
global uniform float gas_portrait_time;
global uniform float gas_clock_minutes;

float watch_pointer(vec2 p, float phase, float reach, float base, float width, float aa) {
	vec2 d=vec2(sin(phase),cos(phase));
	float at=dot(p,d);
	float across=abs(dot(p,vec2(-d.y,d.x)));
	float edge=max(across-width*(1.-.3*at),max(at-reach,-base-at));
	return mark(edge,aa);
}

vec3 watch_dial(vec2 p, vec3 ray) {
	float t=gas_clock_minutes*60.;
	float r=length(p);
	float aa=clamp(.57*length(fwidth(p)),.004,.26);
	float theta=atan(p.x,p.y+.00001);
	float fine=abs(fract(theta*9.549297+.5)-.5)*.10472;
	float coarse=abs(fract(theta*1.90986+.5)-.5)*.523599;
	float quarter=abs(fract(theta*.63662+.5)-.5)*1.570796;
	vec3 gilded=vec3(1.,.806,.48);
	vec3 enamel=vec3(.865,.962,.95);
	float flare=cos(2.*theta-ray.y*1.63+ray.x*1.97);
	vec3 face=mix(vec3(.035,.072,.154),vec3(.08,.351,.46),.5+.5*flare);
	face*=1.-.69*smoothstep(.69,.993,r);
	float dash=mark(max(fine-.012,abs(r-.94)-.037),aa);
	float hour=mark(max(coarse-.042,abs(r-.79)-.111),aa);
	float key=mark(max(quarter-.069,abs(r-.77)-.143),aa);
	vec3 dial=mix(face,gilded,max(max(hour,key),dash*.75));
	float glow=mark(max(coarse-.026,abs(r-.79)-.076),aa);
	dial=mix(dial,enamel,glow);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Physical indices and raised quarter numerals under the dynamic hands.
	vec3 stamp=texture(dial_tile,vec2(.5)+p*vec2(.5,-.5)).rgb;
	float readable=1.-smoothstep(.028,.112,aa);
	float number=smoothstep(.43,.61,stamp.b)*(1.-smoothstep(.618,.696,r));
	float bevel=dot(stamp.rg-.5,vec2(-.62,.79));
	dial=mix(dial,gilded,number*readable);
	dial+=gilded*readable*(bevel*.41+stamp.b*.128);
#endif
	float hr=t*.0001454441;
	float mn=t*.00174532925;
	float sec=max(.0,gas_portrait_time)*.104719755;
	float pointer=max(watch_pointer(p,hr,.504,.118,.063,aa),watch_pointer(p,mn,.829,.121,.04,aa));
	dial=mix(dial,gilded,pointer);
	float fill=max(watch_pointer(p,hr,.478,-.19,.035,aa),watch_pointer(p,mn,.77,-.19,.022,aa));
	dial=mix(dial,enamel,fill);
	dial=mix(dial,vec3(1.,.205,.14),watch_pointer(p,sec,.89,.235,.019,aa));
	dial=mix(dial,gilded,mark(r-.087,aa));
	float gleam=1.-smoothstep(.01,.39,abs(p.y+.48*p.x-.57*ray.x-.26));
	return dial+vec3(.12,.157,.2)*gleam;
}
