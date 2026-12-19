shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 burn;
uniform vec3 draft;
uniform float radius=1.;
varying flat vec4 seed;
varying flat float phase;
varying flat float activity;
varying float slope;
varying flat float across;

// A fixed group of roots on the hood, each feeding a separate curl and
// hot core. Use the simulation clock for the short slowdown and pause.
void vertex(){
	seed=INSTANCE_CUSTOM;
	float t=burn.x;
	float pulse=burn.z;
	float power=burn.y;
	float angle=seed.x*6.2831853;
	vec3 ring=vec3(cos(angle),0.,sin(angle));
	float age=fract(t*(1.06+.83*seed.w)+seed.z);
	float life=1.-smoothstep(.36,1.,age);
	float peak=sin(t*(6.+seed.z*8.)+angle);
	vec3 root=(ring*sqrt(seed.y)*.62+vec3(.0,-.081,0.))*radius;
	vec3 right=INV_VIEW_MATRIX[0].xyz;
	vec3 up=INV_VIEW_MATRIX[1].xyz;
	vec3 point=MODEL_MATRIX[3].xyz;
	float y=1.-UV.y;
	phase=t*(.86+.48*seed.z)+seed.x;
	across=dot(right,draft);
	activity=power;
	slope=y;
	if (INSTANCE_ID<17){
		float height=(.96+1.19*seed.w+.24*peak)*(.23+.77*power+pulse*1.32)*radius;
		float width=(.62+.64*seed.z)*(.48+.66*power+.62*pulse)*radius;
		vec3 lean=(draft*.33+ring*.13)*height*y*y;
		float twist=sin(phase*8.+y*5.)*height*.063*y;
		point+=root+lean+right*(VERTEX.x*width+twist)+vec3(0.,height*y-.077,0.);
		// Preserve some thickness when viewing the flames from above.
		point+=up*height*(y-.32)*.38*abs(up.z*ring.z+up.x*ring.x);
	} else {
		float launch=seed.z*1.44+.63+1.37*pulse;
		vec3 trail=ring*(age*launch*.76)+draft*age*1.78;
		trail.y=(3.36+seed.w*1.72+1.7*pulse)*age-2.37*age*age;
		point+=root+trail*radius;
		float wide=(.009+.019*seed.y)*(.63+life)*radius;
		vec3 fall=normalize(vec3(draft.x+ring.x*.53,3.6-4.74*age,draft.z+ring.z*.53)+up*.19);
		point+=right*VERTEX.x*wide+fall*VERTEX.y*wide*(2.+launch*1.73);
		activity*=life*smoothstep(.0,.09,age);
		slope=2.;
	}
	VERTEX=point;
	MODELVIEW_MATRIX=VIEW_MATRIX;
}

void fragment(){
	float visibility=smoothstep(.26,1.32,-VERTEX.z);
	if(slope>1.5){
		ALBEDO=vec3(2.53,.54,.057);
		ALPHA=visibility*activity*(1.-smoothstep(.18,.51,length(UV-.5)));
	}else{
		float y=slope;
		vec2 uv=vec2(UV.x,UV.y);
		vec2 p=uv*vec2(.109,.057)+vec2(seed.x*1.34,phase*.094);
		vec2 eddy=vec2(texture(grain,p).r,texture(grain,p.yx*1.23+.36).r)-.5;
		vec2 q=p*1.68+eddy*vec2(.119,.054)+vec2(.2*seed.y,phase*.038);
		float flame=texture(grain,q).r;
		float fine=texture(grain,q*2.9+vec2(phase*.059,0.)+eddy*.143).r;
		float field=flame*.83+.17*fine;
		float dx=2.*uv.x-1.+eddy.x*(.47+.56*y)+across*.25*y;
		float edge=smoothstep(.0,.23,min(uv.x,1.-uv.x));
		float shape=1.-length(vec2(dx*(1.02+.86*y),y+.025));
		float base=shape+1.26*(field-.495)+.44*eddy.y-.17*y;
		float hot=smoothstep(.08,.94,base);
		float tongue=smoothstep(-.035,.15,base);
		float tips=smoothstep(.0,.08,y)*(1.-smoothstep(.8,1.,y));
		vec3 deep=art_color(vec3(1.,.202,.022))*.98;
		vec3 middle=art_color(vec3(1.,.616,.066))*1.48;
		vec3 core=art_color(vec3(1.,.935,.62))*2.36;
		vec3 color=mix(mix(deep,middle,smoothstep(.0,.61,hot)),core,smoothstep(.62,1.,hot));
		ALBEDO=color*(.85+burn.z*.69);
		ALPHA=tips*visibility*edge*min(1.,activity*2.)*(.125*smoothstep(-.26,.16,base)+.625*tongue);
	}
}
