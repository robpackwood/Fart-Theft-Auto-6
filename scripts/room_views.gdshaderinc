// Keep both exposures on one sampler. Texture coordinates follow the
// sight line at each window, including a small offset at the sash.
uniform sampler2DArray yard_view:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
#include "res://scripts/glass_finish.gdshaderinc"

vec3 bungalow_view(vec3 position,vec3 to_camera,float day,float grazing){
	float wing=sign(position.x);
	vec2 off=position.zy-vec2(1.911*sign(position.z),1.715);
	vec2 edge=vec2(.977,.796)-abs(off);
	vec3 film=glass_condition(position.zy,edge,.0,length(to_camera));
	float channel=2.*step(.0,wing)+step(.0,position.z);
	// The original four cameras use a 112 degree vertical field of
	// view. The trees are further away than the beams of the viaduct.
	vec2 ray=off/(wing<.0?23.:7.)-to_camera.zy/max(.155,abs(to_camera.x));
	vec2 xy=ray*vec2(wing*.18971,-.33725);
	vec2 uv=clamp(.5+xy+film.x*vec2(.155,.122),.003,.997);
	float blur=1.11+1.7*film.y+1.13*grazing;
	vec3 noon=textureLod(yard_view,vec3(uv,channel),blur).rgb;
	vec3 dusk=textureLod(yard_view,vec3(uv,channel+4.),blur).rgb;
	vec3 scene=mix(.584*dusk,1.29*noon,day);
	vec3 diffuse=vec3(.325,.377,.441)*(.062+.851*day);
	scene=mix(scene,diffuse,.072+.456*film.y+.21*grazing);
	// At night the bright ceiling fixture reflects in the inside pane.
	vec3 bounce=reflect(-normalize(to_camera),vec3(wing,.0,.0));
	float up=smoothstep(.097,.35,bounce.y);
	vec2 hit=position.xz+bounce.xz*(2.716-position.y)/max(.017,bounce.y);
	float d=min(length(hit-vec2(-3.216,-1.006)),length(hit-vec2(1.814,.106)));
	scene+=vec3(1.,.763,.462)*up*(1.-smoothstep(.084,.321,d))*(.214-.142*day);
	return scene*(1.-.32*film.z);
}

float display_box(vec2 p,vec2 center,vec2 half_size,vec2 pixel){
	vec2 q=abs(p-center)-half_size;
	vec2 coverage=1.-smoothstep(-pixel,pixel,q);
	return coverage.x*coverage.y;
}

vec3 workstation(vec2 uv,vec3 accent,vec3 where){
	vec2 aa=max(fwidth(uv),vec2(.0015))*.76;
	vec3 paper=vec3(.578,.765,.836);
	vec3 screen=vec3(.009,.019,.033);
	float seed=hash2(floor(where.xz*vec2(1.,2.)+.5));
	screen+=vec3(.018,.049,.064)*display_box(uv,vec2(.5,.933),vec2(.506,.069),aa);
	screen+=accent*display_box(uv,vec2(.078,.94),vec2(.046,.019),aa);
	for(int j=0;j<3;j++){
		float x=float(j)*.038;
		screen+=paper*.56*display_box(uv,vec2(.96-x,.94),vec2(.008,.012),aa);
	}
	// Header, navigator, value cards and a twelve-column activity plot.
	float row=floor(uv.y*12.);
	float len=.032+.049*hash2(vec2(row,seed));
	vec2 line=vec2(uv.x,fract(uv.y*12.));
	screen+=paper*.481*display_box(line,vec2(.043+len,.5),vec2(len,.085),aa*vec2(1.,12.))*step(row,9.);
	screen+=accent*display_box(uv,vec2(.013,.712),vec2(.006,.042),aa);
	vec2 card=vec2((uv.x-.224)*4.,uv.y);
	float span=hash2(vec2(floor(card.x),seed))*.027+.087;
	float active_card=step(.0,card.x)*step(card.x,3.);
	card.x=fract(card.x);
	screen+=active_card*vec3(.026,.046,.062)*display_box(card,vec2(.5,.72),vec2(.467,.097),aa*vec2(4.,1.));
	screen+=active_card*accent*display_box(card,vec2(.15,.715),vec2(.054,.052),aa*vec2(4.,1.));
	screen+=active_card*paper*display_box(card,vec2(.29+span,.745),vec2(span,.015),aa*vec2(4.,1.));
	screen+=active_card*paper*.38*display_box(card,vec2(.5,.687),vec2(.21,.008),aa*vec2(4.,1.));
	vec2 graph=vec2((uv.x-.23)*16.4,uv.y);
	float j=floor(graph.x);
	float h=.067+.134*hash2(vec2(j,seed))+.014*j*.42;
	float zone=step(.0,j)*step(j,11.);
	vec2 col=vec2(fract(graph.x),uv.y);
	screen+=zone*vec3(.033,.059,.062)*display_box(vec2(uv.x,fract(uv.y*9.)),vec2(.6,.5),vec2(.4,.028),aa*vec2(1.,9.))*step(uv.y,.57);
	screen+=zone*accent*display_box(col,vec2(.336,.097+h),vec2(.213,h),aa*vec2(16.4,1.))*.71;
	screen+=zone*paper*display_box(col,vec2(.693,.097+.59*h),vec2(.101,.59*h),aa*vec2(16.4,1.))*.41;
	return screen;
}
