shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, shadows_disabled;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/swell.gdshaderinc"
global uniform vec4 gas_sun;
OBJECT_VALUE int movement = 3;
uniform sampler2D froth : repeat_enable, filter_linear_mipmap;
uniform vec2 breeze = vec2(.45,-.15);
varying flat float density;
varying flat vec3 radiance;
varying vec2 grain;
varying flat float aerosol;

void vertex(){
	vec4 seed=INSTANCE_CUSTOM;
	float time=tide_clock(TIME);
	float duration=.657+.374*seed.w;
	float age=fract(time/duration+seed.x)*duration;
	float launch=time-age;
	bool ferry=movement==4;
	float speed=ferry?6.85:10.4;
	vec2 forward=MODEL_MATRIX[0].xz;
	float bank=seed.z>.5?1.:-1.;
	vec2 side=MODEL_MATRIX[2].xz*bank;
	// Start at the moving intersection of the flare with the water.
	float u=.755+.211*seed.y;
	float lengthwise=(u*2.-1.)*(ferry?10.8:6.5);
	float radius=(ferry?2.88:1.94)*(1.-.509*pow(u,4.7)-.414*pow(u,10.4)-.071*pow(2.*u-1.,3.));
	vec2 point=MODEL_MATRIX[3].xz+forward*(lengthwise-age*speed)+side*radius;
	vec2 orbit;
	float crest;
	vec3 water=offshore_swell(point,launch,offshore_gain(),1.,orbit,crest);
	float angle=dot(water.xy,forward);
	float cut=clamp(.583+.34*water.z+.62*angle+.17*gas_front.y,.18,1.19);
	float impulse=(ferry?.84:1.16)*cut;
	float toss=fract(41.73*seed.z);
	float lift=(1.56+2.52*toss)*impulse;
	vec2 speed_xz=side*(1.52+2.62*seed.w)*impulse+forward*(.48+seed.y)*1.28;
	point+=age*speed_xz+age*age*breeze*1.63;
	float height=water.z-.068+lift*age-4.905*age*age;
	vec3 centre=(VIEW_MATRIX*vec4(point.x,height,point.y,1.)).xyz;
	vec3 velocity=vec3(speed_xz.x,lift-9.81*age,speed_xz.y);
	vec2 screen=(mat3(VIEW_MATRIX)*velocity).xy;
	vec2 along=normalize(screen+vec2(.001));
	bool mist=fract(333.71*seed.x+57.181*seed.z)<.27;
	aerosol=mist?1.:.0;
	grain=seed.zw+vec2(age*.194,age*.064);
	float width=mist?.083+.107*seed.z+.184*age:.016+.026*seed.w*seed.w;
	float stretch=mist?1.26+.29*length(screen):1.+min(2.,length(screen)*.513);
	centre.xy+=width*(along*VERTEX.x*stretch+vec2(-along.y,along.x)*VERTEX.y);
	POSITION=PROJECTION_MATRIX*vec4(centre,1.);
	float away=length(centre);
	density=(mist?.116:.85)*min(1.,.37+cut)*smoothstep(.0,.052,age)
		*(1.-smoothstep(.54,1.,age/duration))*(1.-smoothstep(43.,82.,away));
	float sun=.34+.61*gas_sun.w+.55*gas_air.w;
	radiance=vec3(.796,.915,1.)*sun*(.642+.59*toss);
}

void fragment(){
	vec2 p=(UV-.5)*2.;
	ALBEDO=radiance;
	float mask=1.-smoothstep(.016,.984,dot(p,p));
	if(aerosol>.5){
		float cell=texture(froth,grain+p*vec2(.065,.112)).b;
		float ragged=texture(froth,grain.yx-p*vec2(.196,.217)).b;
		mask*=clamp(4.21*cell+2.17*ragged-.822,.0,1.72);
	}
	ALPHA=density*mask;
}
