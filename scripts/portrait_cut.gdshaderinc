// The part follows the upper scalp from the temple to the crown.
// Use the same guides on the silhouette, on the scalp and on loose tufts.
float divide(vec3 p) {
	return p.x+.043+.11*(.09-p.z)+.0022*sin(p.z*53.)-.066*(p.y-.18);
}
float volume(vec3 p) {
	return smoothstep(.151,.219,p.y)*smoothstep(-.06,.068,p.z);
}

vec3 haircut(vec3 p, float flyaway, float damp) {
	float parting=divide(p);
	float split=1.-smoothstep(.0,.012,abs(parting));
	float crown=smoothstep(.157,.237,p.y);
	float upper=volume(p);
	float roll=smoothstep(-.018,.021,parting);
	float q=sin(293.*p.x-197.*p.y+118.*p.z+1.1*sin(91.*p.x));
	float h=(.00118*q-.003*split)*upper;
	float top=.0034*roll*(1.-smoothstep(.021,.084,p.x))*upper;
	vec3 tang=vec3(.0014*roll,.00086*q,-.0015)*flyaway;
	vec3 v=tang-.004*crown*vec3(1.,4.43,.26);
	v.y+=h+top-.0033*damp*upper;
	v.z+=(-.0027-.0018*split+.0027*roll+.38*h)*upper;
	v.x+=.007*roll*upper;
	v.x-=p.x*.05*smoothstep(.143,.197,p.y);
	return v;
}
vec3 comb_axis(vec3 p) {
	float roll=smoothstep(-.009,.011,divide(p));
	vec3 side=vec3(.13,-1.,-.31);
	vec3 lift=vec3(mix(-.32,.83,roll),.86,-.41);
	float front=smoothstep(.023,.087,p.z);
	vec3 temple=mix(vec3(.16*sign(p.x),.44,-.83),lift,front);
	vec3 brush=mix(temple,vec3(.57*roll,.11,-.84),smoothstep(.184,.227,p.y));
	return mix(side,brush,smoothstep(.095,.167,p.y));
}

float border(vec3 p) {
	float side=.126-.032*exp(-pow(abs(p.z-.035)*80.,2.));
	float back=.043+.023*smoothstep(-.082,-.038,p.z)+.0024*cos(87.*p.x);
	float edge=mix(back,side,smoothstep(-.051,-.004,p.z));
	float front=.125+.052*smoothstep(.04,.085,p.z);
	float peak=1.-smoothstep(.0,.04,abs(p.x-.007));
	front+=.002*sin(p.x*154.+1.)+.0013*sin(p.x*306.)-.007*peak;
	front-=.002*cos(p.x*94.+1.6);
	edge=mix(edge,front,smoothstep(.032,.05,p.z));
	return p.y-edge;
}

vec4 sweep_cut(vec3 p) {
	float polar=atan(p.x,p.z-.006+.000001);
	float sweep=smoothstep(.141,.221,p.y);
	float front=smoothstep(.02,.074,p.z);
	float roll=step(.0,divide(p));
	float angle=14.*polar/TAU;
	angle+=sign(p.x)*smoothstep(.31,1.24,abs(polar))*.83*smoothstep(.046,.189,p.y);
	angle+=sweep*mix(.25,-.73,roll)*(.21+.79*front);
	angle+=.042*sin(3.7*angle+42.*p.y)+.046*cos(p.y*69.);
	vec4 wall=texture(fibers,vec2(angle,p.y*13.));
	vec2 crown=vec2(p.x+(p.z-.074)*.43*roll+.006*sin(42.*p.z+1.6),p.z);
	crown.x+=.0022*sin(119.*crown.x+1.8);
	vec4 up=texture(fibers,crown*vec2(19.4,9.3));
	float blend=smoothstep(.173,.226,p.y-.016*front);
	vec4 tile=mix(wall,up,blend);
	float clump=sin(17.*angle+sin(p.y*77.)+.83*sin(angle*49.));
	clump=mix(clump,sin(crown.x*451.+2.1*sin(735.*crown.x)),blend);
	tile.r+=.074*clump;
	tile.b+=.124*clump;
	return tile;
}

// Scalp fibres under the shoulder-length cut.
vec4 loose_strands(vec3 p) {
	float u=atan(p.x,p.z-.006+.000001);
	float wave=.14*sin(p.y*46.+2.1*u)+.051*cos(p.y*84.+7.81*u);
	float brow=.38*smoothstep(.093,.182,p.y);
	vec2 a=vec2(u*2.56+wave+sign(p.x)*brow,p.y*9.);
	float curl=.0032*sin(47.*p.y+24.*p.x)+.0016*cos(69.*p.y+51.*p.x);
	vec2 b=vec2(p.x+curl,p.y)*vec2(21.,13.);
	b.x*=mix(.76,1.,smoothstep(-.101,.078,p.y));
	vec4 lock=mix(texture(fibers,a),texture(fibers,b),smoothstep(.027,.103,-p.z));
	vec2 crown=vec2(p.x+.004*sin(33.*p.z)+.27*p.z,p.z);
	lock=mix(lock,texture(fibers,crown*vec2(21.,8.)),smoothstep(.168,.223,p.y));
	return lock;
}

// Guide the fade up and over each ear. Give the forehead a shallow dip
// and break up the edge at the temples before adding individual fibres.
float fade_border(vec3 p) {
	float temple=smoothstep(.039,.073,abs(p.x));
	float front=.168-.009*temple+.003*sin(113.*p.x+.31)+.0017*cos(242.*p.x);
	float side=.107+.014*smoothstep(.004,.033,p.z)-.026*exp(-pow(abs(p.z-.039)*91.,2.));
	float nape=.041+.026*smoothstep(-.086,-.041,p.z);
	float edge=mix(nape,side,smoothstep(-.048,.004,p.z));
	return p.y-mix(edge,front,smoothstep(.038,.083,p.z));
}

void style_fringe(vec3 p, float person, float wet, inout vec3 at, inout vec3 n) {
	float fringe=smoothstep(.038,.093,p.z)*(1.-smoothstep(.162,.219,p.y));
	float side=smoothstep(.047,.088,abs(p.x));
	float lock=sin(224.*p.x+173.*p.z+4.*person);
	float bundle=.72*sin(103.*p.x+33.*p.z+2.07)+.27*lock;
	float puff=smoothstep(.079,.168,p.y);
	at.x+=fringe*(pixie?-.0031:.0024)*bundle;
	at.y+=fringe*((pixie?.0029:.0063)+.0049*bundle-.0022*wet);
	at.z+=fringe*(.0027*bundle-.0025);
	at.x*=1.-.042*side*(1.-puff);
	at.z+=.0028*(1.-smoothstep(.065,.14,p.y));
	n=normalize(n+vec3(.088*lock,.08*bundle,.0)*fringe);
}
vec4 cut_strands(vec3 p) {
	float front=smoothstep(.015,.086,p.z);
	float sweep=atan(p.x,p.z+.000001);
	float angle=sweep*2.64-.043*cos(31.*p.y+7.*sweep);
	float bend=.057*sin(59.*p.y+angle*3.73)+.023*cos(101.*p.y+4.1*angle);
	float slope=mix(2.8,pixie?-9.3:-5.4,front);
	angle+=slope*(p.y-.154)+bend+.087*sin(5.1*angle+11.*p.y);
	vec4 fibres=texture(fibers,vec2(angle,p.y*10.2));
	vec2 crown=vec2(p.x+.47*p.z+.0041*sin(37.*p.z),p.z);
	crown.x+=.0016*sin(142.*crown.x+1.8);
	vec4 up=texture(fibers,crown*vec2(19.4,10.));
	float blend=smoothstep(.174,.224,p.y-.015*front);
	vec4 tile=mix(fibres,up,blend);
	tile.r+=.09*sin(angle*16.+.42*sin(23.*angle)+p.y*17.);
	return tile;
}
