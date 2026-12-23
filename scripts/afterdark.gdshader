shader_type canvas_item;
render_mode unshaded;

// Title artwork and city captures. The rain is drawn here instead of being
// baked into the shots, so it keeps falling throughout a transition.
uniform int shot = 0;
uniform float phase = 0.0;
uniform float seconds = 0.0;
uniform float opacity = 1.0;
uniform sampler2D palace : filter_linear_mipmap, repeat_disable;

// The two covers share a street. Project the same lit lettering onto
// both fascias in artwork space so it follows the pan and the zoom.
vec3 storefront(vec3 street, vec2 at, vec2 center, vec2 span, float grade, float taper) {
	vec2 d=at-center;
	d.y+=d.x*grade;
	vec2 p=d/vec2(span.x,span.y*(1.+taper*d.x/span.x));
	float lod=max(0.,log2(fwidth(at.x)*789./span.x));
	if(abs(p.x)>.60 || abs(p.y)>.92) return street;
	vec2 edge=smoothstep(vec2(.51,.61),vec2(.60,.92),abs(p));
	vec2 trim=smoothstep(vec2(.495,.49),vec2(.504,.52),abs(p));
	float core=textureLod(palace,p+.5,lod+.55).a*(1.-max(trim.x,trim.y));
	float bloom=textureLod(palace,p+.5,lod+2.4).a*(1.-max(edge.x,edge.y));
	vec3 lit=vec3(.038,.093,.209)+vec3(.035,.27,.42)*bloom+vec3(.64,.90,1.)*core;
	return mix(lit,street,max(edge.x,edge.y));
}

float noise(vec2 p){
	vec3 n=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	n+=dot(n,n.yzx+33.33);
	return fract((n.x+n.y)*n.z);
}

float rain(vec2 p, vec2 count, float speed, float lean){
	float col=(p.x+p.y*lean)*count.x;
	float r=noise(vec2(floor(col),speed));
	float row=(p.y-seconds*speed*(.8+.36*r))*count.y+42.0*r;
	float id=noise(floor(vec2(col,row)));
	float width=max(.045,fwidth(col)*.63);
	float streak=1.-smoothstep(0.,width,abs(fract(col)-.1-.8*id));
	float drop=fract(row);
	return step(.68,id)*streak*min(.07/width,1.)*smoothstep(.03,.17,drop)*(1.-smoothstep(.17,.24+.16*r,drop));
}

float haze(vec2 uv,vec2 center,vec2 radius){
	vec2 p=(uv-center)/radius;
	return exp(-dot(p,p));
}

vec3 beam(vec2 p,vec2 lamp){
	float glow=haze(p,lamp,vec2(.026,.034));
	float glass=haze(p,lamp,vec2(.095,.0035));
	return vec3(.54,.74,1.)*(glow*.46+glass*.36);
}

// Individual sparks rise in loose columns, with a different drift per row.
float embers(vec2 uv,vec2 density,float speed){
	vec2 p=uv*density;
	float r=noise(vec2(floor(p.x),speed));
	p.y+=seconds*speed*(.72+r*.44);
	vec2 id=floor(p);
	float seed=noise(id);
	vec2 d=fract(p)-vec2(.5+.23*sin(5.*seed+seconds*1.43),.5);
	d.x+=.22*d.y;
	float spark=1.-smoothstep(.01,.057+.043*seed,length(d*vec2(1.,.28)));
	float pulse=sin(3.14159*fract(p.y));
	return step(.71,seed)*spark*pulse*(.78+.22*sin(seconds*5.+seed*14.));
}

void fragment(){
	float arc=phase*phase*(3.0-2.0*phase);
	float zoom=(shot==1 || shot==3) ? 1.-arc : arc;
	// The opening illustration includes its own clear space for the menu.
	vec2 uv=shot==7 ? mix(UV,vec2(.67,.245),.014*zoom) : mix(UV,vec2(.68,.43),.046*zoom);
	vec2 pos=uv;
	if(shot==0 || shot==2 || shot==3 || shot==8){
		// Ripple only the low band of reflected light below the tires.
		float road=smoothstep(.69,.83,uv.y);
		float drift=sin(uv.x*96.+seconds*1.65)*sin(uv.y*430.-seconds*4.8);
		pos.y+=drift*.0019*road;
	}
	vec3 c=texture(TEXTURE,pos).rgb;
	if(shot==7){
		vec2 at=pos*vec2(3840.,2160.);
		c=storefront(c,at,vec2(1088.,1176.),vec2(272.,34.),.014,0.);
		c=storefront(c,at,vec2(3440.,991.),vec2(325.,55.),.197,.22);
	}
	float l=dot(c,vec3(.25,.65,.10));
	if(shot!=7){
		c=mix(vec3(l),c,1.115);
		c=c*vec3(1.14,1.105,1.09)+vec3(0.0,.002,.008);
	}
	if(shot==0){
		c+=beam(uv,vec2(.599,.488))+beam(uv,vec2(.407,.47))*.62;
		c+=vec3(.04,.16,.35)*haze(uv,vec2(.458,.674),vec2(.086,.04));
	}
	if(shot==1){
		c+=vec3(1.,.62,.26)*.175*haze(uv,vec2(.751,.18),vec2(.212,.37));
		c*=vec3(.967,.964,.983);
		float sun=sin(uv.x*159.+uv.y*400.+seconds)*sin(uv.x*56.-uv.y*132.+seconds*2.);
		c+=vec3(.12,.09,.05)*sun*haze(uv,vec2(.64,.69),vec2(.089,.164))*smoothstep(.66,.91,l);
	}
	if(shot==2){
		c+=beam(uv,vec2(.597,.466))+beam(uv,vec2(.868,.449));
		float level=.5+.5*sin(seconds*6.2);
		vec2 blue=vec2(.437,.326);
		vec2 red=blue+vec2(.037,-.002);
		vec3 cool=vec3(.055,.29,1.0)*(.2+level);
		vec3 warm=vec3(1.,.061,.035)*(1.2-level);
		c+=cool*(haze(uv,blue,vec2(.061,.068))*.65+haze(uv,blue,vec2(.079,.007)));
		c+=warm*(haze(uv,red,vec2(.061,.068))*.65+haze(uv,red,vec2(.079,.007)));
		c+=(warm+cool)*.42*haze(uv,blue+vec2(.027,.253),vec2(.078,.132))*(.43+l);
	}
	if(shot==3){
		// A gentle pulse in the high windows and on the flooded pavement.
		float passing=.5+.5*cos(seconds*1.25);
		c+=vec3(.07,.058,.029)*passing*haze(uv,vec2(.669,.416),vec2(.048,.054));
		c+=vec3(.054,.039,.017)*passing*haze(uv,vec2(.668,.844),vec2(.04,.133));
	}
	if(shot==4){
		vec2 hub=vec2(.612,.408);
		vec2 spoke=(uv-hub)*vec2(7.82,4.19);
		float theta=atan(spoke.y,spoke.x+.00001);
		float sweep=pow(.5+.5*cos(4.*theta+seconds*2.13),3.);
		float radius=length(spoke);
		float crown=exp(-92.*(radius-1.)*(radius-1.));
		vec3 chase=mix(vec3(.22,.81,1.),vec3(1.,.44,.14),.5+.5*sin(3.*theta+seconds*.85));
		c+=chase*crown*(.065+.52*sweep)*(.53+smoothstep(.43,.96,l));
		c+=chase*.19*sweep*exp(-12.*radius*radius);
		float bulbs=smoothstep(.78,.95,l)*smoothstep(.51,.67,uv.y)*smoothstep(.35,.54,uv.x);
		c+=bulbs*vec3(.23,.135,.04)*(.55+.45*sin(34.*uv.x+14.*uv.y+seconds*3.));
	}
	if(shot==5){
		float fire=smoothstep(.15,.52,c.r-c.b)*smoothstep(.51,.89,c.r);
		float pulse=sin(uv.x*43.+seconds*2.5)*sin(uv.y*23.+seconds*4.);
		c+=fire*vec3(.116,.076,.022)*(.41+pulse);
		float drift=embers(uv,vec2(27.,12.),1.76)+.67*embers(uv,vec2(51.,20.),2.306);
		float side=smoothstep(.33,.54,uv.x)*(1.-smoothstep(.68,.97,uv.y));
		float face=haze(uv,vec2(.69,.274),vec2(.129,.276));
		c+=vec3(1.,.54,.09)*drift*side*(1.-smoothstep(.12,.44,face));
	}
	if(shot==6){
		vec2 a=vec2(.5,.424);
		vec2 b=vec2(.617,.435);
		c+=.84*(beam(uv,a)+beam(uv,b));
		c+=vec3(.12,.19,.29)*haze(uv,vec2(.487,.642),vec2(.126,.036))*(.72+.28*cos(uv.x*41.+seconds*3.));
		c+=vec3(.104,.074,.031)*haze(uv,vec2(.56,.231),vec2(.055,.018));
	}
	if(shot==7){
		// Give both puffs a little backlight behind the dark menu overlays.
		float gas=smoothstep(.03,.23,c.g-c.b)*smoothstep(.0,.06,c.g-c.r)
			*smoothstep(.54,.63,uv.y)*(1.-smoothstep(.78,.81,uv.y));
		c+=vec3(.105,.265,.015)*gas;
		c+=vec3(.065,.067,.067)*smoothstep(.56,.82,l)*haze(uv,vec2(.544,.51),vec2(.05,.09));
		// Reflections on the tower beacon and the edge of the aviators.
		float spark=pow(.5+.5*cos(seconds*3.14),8.);
		c+=vec3(1.,.71,.21)*(.048+.097*spark)*haze(uv,vec2(.463,.122),vec2(.02,.039));
		c+=vec3(.57,.82,1.)*.36*spark*haze(uv,vec2(.759,.242),vec2(.012,.003));
	}
	if(shot==8){
		c+=beam(uv,vec2(.589,.619))+.89*beam(uv,vec2(.741,.612));
		float sign=haze(uv,vec2(.63,.325),vec2(.19,.056));
		c+=vec3(.089,.21,.254)*sign*(.85+.15*cos(seconds*2.22));
		c+=vec3(.063,.134,.18)*haze(uv,vec2(.705,.813),vec2(.08,.15));
	}
	if(shot==0 || shot==2 || shot==3 || shot==6 || shot==8){
		float drops=rain(uv,vec2(125.,10.),1.39,.083)+.65*rain(uv,vec2(216.,17.),.73,.057);
		c+=vec3(.195,.235,.27)*drops;
	}
	// A soft diagonal pass follows the cuts in the menu lettering.
	float boundary=mix(-.31,1.48,opacity);
	float edge=uv.x+uv.y*.17-boundary;
	float mask=1.-smoothstep(-.28,.24,edge);
	c+=vec3(.16,.09,.035)*exp(-135.*edge*edge);
	COLOR=vec4(c,mask);
}
