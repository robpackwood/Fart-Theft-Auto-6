shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/gauge_digits.gdshaderinc"
global uniform vec4 gas_sun;
uniform sampler2D chart : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
OBJECT_VALUE vec4 readings OBJECT_SLOT(0)=vec4(.0);
OBJECT_VALUE vec4 navigator OBJECT_SLOT(1)=vec4(.0);
OBJECT_VALUE vec4 turns_ab OBJECT_SLOT(2)=vec4(.0);
OBJECT_VALUE vec4 turns_cd OBJECT_SLOT(3)=vec4(.0);
OBJECT_VALUE vec4 turns_ef OBJECT_SLOT(4)=vec4(.0);
OBJECT_VALUE vec4 turns_gh OBJECT_SLOT(5)=vec4(.0);
varying flat int channel;
varying vec3 panel;

void vertex(){
	// The two moving Blender hands use reserved paint IDs.
	channel=COLOR.b<.001 && max(COLOR.r,COLOR.g)>.999 ? (COLOR.r>.999?1:2) : 0;
	if(channel!=0){
		vec2 pivot=vec2(channel==1?-.512:-.346,.849);
		float at=clamp(channel==1?readings.x/160.:readings.y,.0,1.);
		float a=PI*(1.25-1.5*at);
		mat2 rotate=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		VERTEX.xy=pivot+rotate*(VERTEX.xy-pivot);
		NORMAL.xy=rotate*NORMAL.xy;
	}
	panel=VERTEX;
}

float span(vec2 v,vec2 a,vec2 b){
	vec2 d=b-a;
	float u=clamp(dot(v-a,d)/max(.0001,dot(d,d)),.0,1.);
	return length(v-a-u*d);
}

vec3 navigator_display(vec2 screen,float pixel){
	// The vehicle sits below centre to show a longer stretch ahead.
	vec2 road=screen*583.+vec2(.0,15.);
	float yaw=navigator.z;
	vec2 forward=vec2(-sin(yaw),-cos(yaw));
	vec2 right=vec2(-forward.y,forward.x);
	vec2 world=navigator.xy+mat2(right,forward)*road;
	float aa=clamp(pixel*451.,.16,2.45);
	vec3 ink=textureLod(chart,.5+world/vec2(2048.,1536.),max(.0,log2(pixel*557.))).rgb;
	vec2 previous=navigator.xy;
	float trail=1000.;
	for(int i=0;i<8;i++){
		if(float(i)>=abs(navigator.w)){break;}
		vec4 pair=i<2?turns_ab:(i<4?turns_cd:(i<6?turns_ef:turns_gh));
		vec2 next=i%2==0?pair.xy:pair.zw;
		trail=min(trail,span(world,previous,next));
		previous=next;
	}
	ink*=.42+.58*smoothstep(2.24-aa,2.46+aa,trail);
	ink=mix(ink,vec3(.018,.765,.895),1.-smoothstep(1.16-aa,1.42+aa,trail));
	if(navigator.w>.0){
		float goal=length(previous-world);
		ink=mix(ink,vec3(.964,.258,.042),1.-smoothstep(3.48-aa,3.87+aa,goal));
		ink=mix(ink,vec3(1.),1.-smoothstep(1.08-aa,1.37+aa,goal));
	}
	// Cut the notch and both sloped edges in map metres.
	float arrow=max(abs(road.x)*1.88+road.y-5.,-2.2-road.y-abs(road.x)*.47);
	ink*=.18+.82*smoothstep(.47-aa,1.57+aa,arrow);
	ink=mix(ink,vec3(.993,.685,.131),1.-smoothstep(-.22-aa,.17+aa,arrow));
	// Speed tile in the driver's corner, below the route.
	vec2 tile=screen-vec2(-.123,-.043);
	float field=max(abs(tile.x)-.018,abs(tile.y)-.011);
	ink=mix(ink,vec3(.008,.024,.044),1.-smoothstep(-.001,.0,field));
	ink+=vec3(.8,.941,1.)*figures(tile/vec2(.0062,.0073),min(999.,readings.x),clamp(pixel/.008,.024,.35));
	return ink;
}

void fragment(){
	vec2 at=panel.xy;
	float pixel=max(.000021,max(length(dFdx(at)),length(dFdy(at))));
	bool rpm=at.x>-.429;
	vec2 offset=at-vec2(rpm?-.346:-.512,.849);
	float radius=length(offset);
	bool dial=radius<.0696 && panel.z<-.8665 && panel.z>-.884;
	bool display=panel.z>-.862 && panel.z<-.857 && abs(at.x)<.147 && abs(at.y-.831)<.0591;
	vec3 dye=COLOR.rgb;
	float metal=smoothstep(.34,.59,dye.g)*(1.-smoothstep(.08,.23,abs(dye.b-dye.r)));
	float shade=mix(.57,.92,smoothstep(.37,1.,panel.y));
	vec3 pigment=art_color(dye);
	float night=1.-smoothstep(.08,.91,gas_sun.w);
	float level=readings.w*(.76+.44*night);
	float lit=smoothstep(.64,.84,max(dye.r,dye.b))*float(panel.z<-.838);
	ALBEDO=pigment*shade;
	EMISSION=pigment*(lit*.49*level+smoothstep(-.83,-.4,panel.z)*.076);
	METALLIC=metal*.76;
	ROUGHNESS=mix(.68,.24,metal);
	CLEARCOAT=(display||dial)?.69:.0;
	CLEARCOAT_ROUGHNESS=.16;
	if(display){
		ALBEDO=art_color(vec3(.031,.042,.05));
		EMISSION=navigator_display(at-vec2(.0,.831),pixel)*level;
		METALLIC=.13;
		ROUGHNESS=.297;
	}else if(channel!=0){
		ALBEDO=art_color(vec3(.996,.175,.052));
		EMISSION=vec3(1.66,.097,.026)*level;
	}else if(dial){
		float divs=rpm?7.:8.;
		float a=atan(offset.x,offset.y+.0000001);
		float index=round(clamp(a/(1.5*PI)+.5,.0,1.)*divs);
		float angle=(index/divs-.5)*1.5*PI;
		vec2 label=offset-.045*vec2(sin(angle),cos(angle));
		float digits=figures(label/vec2(.00325,.00425),index*(rpm?1.:20.),clamp(pixel/.004,.03,.31));
		float fine=1.-smoothstep(.0012,.0045,pixel);
		float markings=digits*fine;
		if(rpm && readings.w>.5){
			markings+=digit((offset+vec2(.0,.028))/.006,int(readings.z),clamp(pixel/.006,.04,.33))*fine;
		}
		vec3 print_ink=markings*vec3(.711,.876,1.);
		ALBEDO+=print_ink*.68;
		EMISSION+=(print_ink+.22*pigment)*level;
		ROUGHNESS=.377;
	}
	AO=shade;
}
