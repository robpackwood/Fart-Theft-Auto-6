shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"

global uniform vec4 gas_sun;
global uniform vec4 gas_front;
global uniform vec3 gas_sky;
global uniform vec3 gas_horizon;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D steel : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sandstone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
// Minute hand axis in XY, hour hand in ZW. Noon points straight up.
uniform vec4 hands=vec4(0.,1.,0.,1.);
varying vec3 local;
varying vec3 world;
varying vec3 axis;
varying vec2 clock_at;

void vertex(){
	// Each of the four faces has its own horizontal and vertical axes.
	// Animate the real engraved hands, counterweights and raised inlays.
	vec3 face=abs(VERTEX.z)>abs(VERTEX.x)?vec3(0.,0.,sign(VERTEX.z)):vec3(sign(VERTEX.x),0.,0.);
	vec3 up=vec3(0.,1.,0.);
	vec3 right=cross(up,face);
	clock_at=vec2(dot(right,VERTEX),VERTEX.y-2.817);
	if(abs(UV2.x-17.5)<.6){
		vec2 v=UV2.x<17.5?hands.zw:hands.xy;
		mat2 turn=mat2(vec2(v.y,-v.x),v.xy);
		vec2 d=turn*clock_at;
		VERTEX=right*d.x+up*(d.y+2.817)+face*dot(face,VERTEX);
		vec2 n=turn*vec2(dot(right,NORMAL),NORMAL.y);
		NORMAL=right*n.x+up*n.y+face*dot(face,NORMAL);
	}
	local=VERTEX;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

float hand_shadow(vec2 d,vec2 v,float len,float thick,float aa){
	vec2 delta=d-clamp(dot(v,d),-.263,len)*v;
	return 1.-smoothstep(thick,thick+.024+aa,length(delta));
}

void fragment(){
	int part=int(UV2.x+.5);
	vec2 uv=vec2(abs(axis.x)>.69?world.z:world.x,-world.y);
	if(abs(axis.y)>.74)uv=world.xz;
	vec3 flecks=texture(patina,uv*vec2(.45,.39)).rgb;
	vec3 metal=texture(steel,uv*vec2(1.42,.62)).rgb;
	float wear=smoothstep(.52,.83,.72*flecks.r+.29*flecks.g+.17*metal.r);
	float night=1.-smoothstep(.012,.32,gas_sun.w);
	float current=city_supply(world);
	float damp=gas_front.y*smoothstep(-.29,.6,axis.y+.19*metal.b);
	vec3 tint=art_color(COLOR.rgb);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec3 sky=art_color(mix(gas_horizon,gas_sky,smoothstep(.04,.57,ray.y)));
	float rough=.56;
	float conductor=.09;
	float shine=.0;
	float foot=smoothstep(-.1,.88,local.y);
	EMISSION=vec3(.0);
	if(part==16){
		float r=length(clock_at);
		float aa=clamp(length(fwidth(clock_at)),.0,.16);
		float shadow=max(hand_shadow(clock_at+vec2(.016,.04),hands.xy,1.413,.023,aa),
			hand_shadow(clock_at+vec2(.023,.062),hands.zw,.96,.053,aa));
		float rim=smoothstep(1.37,1.75,r);
		float glow=1.-smoothstep(.05,.625,abs(r-1.149));
		vec3 milk=art_color(vec3(1.,.844,.533));
		EMISSION=current*milk*(.038+night*(.655+.34*glow))*(1.-rim*.37);
		tint*=1.-.34*shadow-.29*rim;
		rough=.26;
		shine=.036;
	}else if(part==17 || part==18 || part==21){
		conductor=.26;
		rough=.28;
	}else if(part==20 || part==4){
		vec3 stone=texture(sandstone,uv*.294).rgb;
		tint*=.731+.48*stone+.11*metal.g;
		tint*=1.-.21*wear;
		EMISSION=tint*current*night*.13*(1.-smoothstep(.69,4.51,local.y));
		rough=.813;
	}else if(part==7){
		EMISSION=tint*current*(.26+2.41*night);
		rough=.34;
	}else if(part==19){
		float run=dot(local.xz,vec2(1.));
		float cell=(local.y-5.46)*4.46;
		float seam=abs(fract(cell+.01)-.5);
		float joint=smoothstep(.454,.493,seam)*(1.-smoothstep(.028,.312,fwidth(cell)));
		float wash=.84+.17*metal.g+.18*flecks.g-.31*joint;
		tint=mix(tint,art_color(vec3(.168,.346,.302)),wear*.69)*wash;
		tint*=.96+.05*sin(floor(cell)*11.+run);
		rough=.54;
		conductor=.49;
		shine=.13;
	}else{
		tint*=.836+.233*metal.r;
		tint=mix(tint,art_color(vec3(.287,.531,.439)),.27*wear);
		conductor=.76;
		rough=.28;
		shine=.174;
	}
	ALBEDO=tint*(.73+.27*foot)*(1.-.145*damp);
	METALLIC=conductor;
	ROUGHNESS=clamp(rough+.112*(metal.g-.5)-.188*damp,.17,.94);
	float rim=pow(max(0.,1.-dot(NORMAL,VIEW)),3.);
	EMISSION+=sky*(shine+damp*.038)*(.33+.67*rim);
}
