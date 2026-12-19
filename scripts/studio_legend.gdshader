shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D silkscreen : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grit : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int panel = 0;

float shadow(vec2 p,float r,vec2 offset){
	return 1.-smoothstep(r*.75,r*1.32,length(p-offset));
}
void fragment(){
	vec3 ink=texture(silkscreen,UV).rgb;
	vec2 edge=min(UV,1.-UV);
	float border=min(edge.x,edge.y);
	vec3 c=ink;
	float grain=texture(grit,UV*vec2(1.17,73.44)).r;
	float dust=texture(grit,UV*vec2(16.45)).r;
	float haze=texture(grit,UV*3.5).r;
	float brush=grain*.59+dust*.28+haze*.13;
	if(panel<2){
		vec2 p=(UV-.5)*vec2(panel==1?.658:.739,panel==1?.768:.739);
		float dim=.9+.14*(.5-UV.y)+.38*(brush-.5);
		float gleam=pow(max(.0,1.-abs(.09+p.x+.49*p.y+.19*VIEW.x)),6.);
		vec2 skew=vec2(.009,.015);
		if(panel==0){
			dim*=1.-.7*shadow(p-vec2(-.041,-.005),.281,skew);
			dim*=1.-.58*shadow(p-vec2(.285,-.222),.075,skew);
			dim*=1.-.52*shadow(p-vec2(-.315,.151),.046,skew);
			dim*=1.-.45*shadow(p-vec2(.282,.102),.029,skew);
		}else{
			vec2 knob=vec2(mod(p.x+.0598,.1196)-.0598,p.y+.233);
			dim*=1.-.8*shadow(knob,.048,skew);
			dim*=1.-.34*shadow(knob,.056,skew*1.65);
			dim*=1.-.29*exp(-abs(knob.x)*31.)*(1.-smoothstep(.01,.135,abs(p.y+.031)));
			dim*=1.-.67*shadow(vec2(mod(p.x+.0995,.199)-.0995,p.y-.254)*vec2(.9,1.25),.091,skew);
		}
		c*=dim;
		c+=ink*(gleam*.36+.15*smoothstep(.39,.74,dust)*gleam);
		c*=.68+.31*smoothstep(.0,.04,border);
		float nick=smoothstep(.61,.82,max(grain,dust)+.13*(1.-smoothstep(.0,.019,border)));
		c+=nick*vec3(.22,.19,.16);
	}else if(panel==2){
		float oval=length((UV-.5)*vec2(.94,.59));
		float strip=1.-smoothstep(.0,.078,abs(UV.x+.28*UV.y-.16*VIEW.x-.47));
		c*=1.03-.48*oval*oval-.24*(1.-smoothstep(.0,.084,border));
		c+=vec3(.088,.072,.052)*strip;
	}else if(panel==3){
		c*=.95+.12*dust;
		c*=1.-.36*shadow(UV-.5,.078,vec2(.029,.061));
	}else{
		c*=1.13+.11*(haze-.5);
		c*=.65+.35*smoothstep(.0,.074,border);
	}
	ALBEDO=c;
}
