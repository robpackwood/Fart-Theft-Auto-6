// Preserve the outer glass and the lit pendant fixtures. Behind them,
// three planes move independently with the angle of the street view.
float kitchen_rect(vec2 q, vec2 half_size, float corner, float aa) {
	vec2 bound=abs(q)-half_size+vec2(corner);
	float distance_to_corner=length(max(bound,vec2(0.)))+min(max(bound.x,bound.y),0.)-corner;
	return 1.-smoothstep(-aa,aa,distance_to_corner);
}

vec3 dining_room(vec2 pane,vec2 view,float seed) {
	float aa=clamp(length(fwidth(pane))*.62,.002,.065);
	vec2 wall=pane-view*vec2(.359,.514);
	float warm=sin(wall.x*12.57+.43)*.5+.5;
	vec3 room=mix(vec3(.261,.107,.07),vec3(.585,.327,.145),warm);
	// Staggered, green glazed brick with a warm brass rail.
	vec2 brick=wall*vec2(8.,9.);
	brick.x+=floor(brick.y)*.5;
	float light=fract(dot(floor(brick),vec2(.224,.727))+.61*seed);
	float edge=kitchen_rect(fract(brick)-.5,vec2(.48,.467),.052,aa*7.);
	vec3 tile=mix(vec3(.36,.298,.211),vec3(.084,.21,.173)*(.83+light*.57),edge);
	room=mix(room,tile,smoothstep(.457,.477,wall.y));
	room+=vec3(.48,.354,.13)*kitchen_rect(vec2(0.,wall.y-.473),vec2(1.,.015),.0,aa);
	// Small framed sunset prints over a fluted booth.
	vec2 picture=vec2(fract(wall.x*2.-.21)-.5,wall.y-.265);
	vec3 print_color=mix(vec3(.341,.47,.47),vec3(.98,.575,.244),smoothstep(-.11,.02,picture.y));
	print_color+=vec3(.26,.368,.42)*(1.-smoothstep(.034,.036,length((picture+vec2(.034,.015))*vec2(.94,1.))));
	print_color=mix(print_color,vec3(.161,.171,.15),smoothstep(.0,.008,picture.y-.038-.046*abs(sin(picture.x*6.))));
	room=mix(room,vec3(.15,.073,.044),kitchen_rect(picture,vec2(.159,.128),.009,aa));
	room=mix(room,vec3(.865,.747,.53),kitchen_rect(picture,vec2(.147,.114),.0,aa));
	room=mix(room,print_color,kitchen_rect(picture,vec2(.123,.09),.0,aa));
	vec2 bench=pane-view*vec2(.247,.321);
	float ribs=abs(fract(bench.x*18.)-.5);
	vec3 vinyl=vec3(.571,.085,.066)*(.61+.46*smoothstep(.0,.29,ribs));
	vinyl+=vec3(.23,.117,.062)*(1.-smoothstep(.01,.124,abs(bench.y-.578)));
	room=mix(room,vinyl,smoothstep(.548-aa,.548+aa,bench.y));
	room+=vec3(.41,.375,.24)*kitchen_rect(vec2(.0,bench.y-.565),vec2(1.,.009),.0,aa);
	// Two bistro tables with chromed edges, plates and sauce bottles.
	vec2 close=pane-view*vec2(.123,.175);
	vec2 top=vec2(fract(close.x*2.)-.5,close.y-.801);
	room=mix(room,vec3(.19,.142,.093),kitchen_rect(top-vec2(0.,.173),vec2(.038,.18),.0,aa));
	room=mix(room,vec3(.582,.473,.332),kitchen_rect(top,vec2(.438,.044),.027,aa));
	room=mix(room,vec3(.983,.835,.61),kitchen_rect(top+vec2(0.,.024),vec2(.434,.021),.014,aa));
	room+=vec3(.39,.391,.325)*kitchen_rect(top-vec2(0.,.011),vec2(.431,.006),.004,aa);
	float plate=length(vec2((abs(top.x)-.219)*.78,(top.y+.058)*4.77));
	room=mix(room,vec3(.92,.861,.773),1.-smoothstep(.093-aa,.093+aa,plate));
	vec2 jar=vec2(abs(top.x)-.043,top.y+.129);
	float neck=smoothstep(.027,.077,-jar.y);
	float bottle=kitchen_rect(jar,vec2(.031-.021*neck,.08),.009,aa);
	vec3 sauce=top.x<0.?vec3(.91,.135,.073):vec3(.922,.567,.054);
	sauce*=.75+.35*smoothstep(-.03,.02,jar.x);
	sauce+=vec3(.234,.173,.12)*kitchen_rect(jar-vec2(.013,.01),vec2(.005,.035),.004,aa);
	room=mix(room,sauce,bottle);
	return room;
}
