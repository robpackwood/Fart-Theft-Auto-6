shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float clock = 0.;
uniform vec3 pads = vec3(0.);
uniform float left = 0.;
uniform float right = 0.;
varying vec3 local;
varying vec3 world;
varying vec3 axis;

void vertex() {
	local = VERTEX;
	float type = UV.x;
	// The speaker surrounds stay fixed as the paper cones move.
	if (abs(type-6.)<.5) {
		float low = MODEL_MATRIX[3].x>0. ? right : left;
		VERTEX.z += sin(clock * 211.) * .007 * low;
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	axis = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float softbox(vec3 ray,vec3 dir,float spread) {
	return pow(max(0.,dot(ray,normalize(dir))),spread);
}

void fragment() {
	vec3 n=normalize(axis)*(FRONT_FACING?1.:-1.);
	vec3 v=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
	vec3 reflect_dir=reflect(-v,n);
	vec3 warm=vec3(1.,.71,.49);
	vec3 cool=vec3(.26,.72,1.);
	vec3 key=normalize(vec3(-.61,.84,.29));
	float tilt=max(.0,dot(n,key));
	float edge=pow(1.-clamp(dot(n,v),0.,1.),3.);
	float t=UV.x;
	vec2 uv=local.xz+local.y*vec2(.29,1.);
	float grit=texture(grain,uv*21.).r;
	float polish=texture(grain,uv*vec2(1.4,68.)).r;
	vec3 fill=vec3(.38,.41,.51)+vec3(.27,.22,.16)*n.y;
	fill+=.58*warm*tilt+.38*cool*max(0.,dot(n,normalize(vec3(.8,.43,-.32))));
	vec3 col=COLOR.rgb;
	vec3 color=col*max(fill,vec3(.19));
	float panel=softbox(reflect_dir,vec3(-.46,.92,.06),34.);
	float bar=softbox(reflect_dir,vec3(.76,.42,-.2),61.);
	float bounce=softbox(reflect_dir,vec3(.01,1.,-.8),12.);
	vec3 shines=warm*panel+cool*bar;
	
	if (abs(t-2.)<.5){
		// Brushed aluminium, two strips of overhead light and a cool rim.
		float gloss=1.-smoothstep(.06,.25,abs(reflect_dir.y-.19));
		color*=.42+.32*reflect_dir.y+.22*gloss+.42*polish;
		color+=shines*.61+vec3(.19,.26,.36)*bounce+.31*edge;
		color+=.31*warm*softbox(reflect_dir,vec3(-.86,.35,.6),65.);
	} else if(abs(t-3.)<.5){
		color=col*1.27;
	} else if(abs(t-4.)<.5){
		vec2 st=vec2(.79*local.x, local.z*5.+local.y*6.);
		st.y+=.08*texture(grain,uv*.63).r+.009*sin(8.6*st.x);
		float grain1=texture(grain,st*vec2(1.,1.8)).r;
		float grain2=texture(grain,st*vec2(2.,8.)).r;
		color*=.31+.85*grain1+.52*grain2+.052*sin(st.y*105.+grain1*11.);
		color+=.09*edge+.12*shines+.069*bounce;
	} else if(abs(t-5.)<.5){
		// Concentric vinyl cuts. Feather the tightly spaced ridges as
		// they approach subpixel width, leaving the broad bands intact.
		float radius=length(local.xz);
		vec2 groove=normalize(local.xz+vec2(.00001));
		float glint=dot(groove,normalize(v.xz+vec2(.0001)));
		float fine=1.-smoothstep(.00041,.0025,fwidth(radius));
		float rings=.012*sin(2270.*radius)+.027*fine*sin(4913.*radius);
		float cut=smoothstep(.07,.16,abs(fract(radius*31.)-.5));
		float beam=pow(abs(glint),23.)*.36+pow(abs(glint),3.)*.14;
		float sheen=pow(abs(dot(groove,vec2(-.76,.6499))),26.);
		vec3 rainbow=.7+.3*sin(radius*144.+vec3(.0,2.,4.));
		color=vec3(.057,.064,.09)+rings+.025*cut+.035*grit;
		color+=beam*mix(vec3(.68,.77,1.),rainbow,.42)*(.31+.75*cut)+.21*sheen*warm;
	} else if(abs(t-6.)<.5 || abs(t-7.)<.5) {
		color+=.12*shines+.15*edge+.047;
		color*=.82+.44*grit;
	} else if(abs(t-8.)<.5) {
		vec2 st=local.xy*193.;
		float holes=smoothstep(.19,.32,length(fract(st)-.5));
		color*=mix(.69,holes,1.-smoothstep(.23,.77,fwidth(st.x)));
	} else if(abs(t-9.)<.5) {
		float lane=step(.0,local.x);
		float meter=mix(left,right,lane);
		float lit=step(local.y,.21+.121*meter);
		color=col*(.21+1.28*lit);
	} else if(abs(t-10.)<.5) {
		float press=abs(local.x)<.087?pads.y:(local.x<.0?pads.x:pads.z);
		color=col*(.82+.57*press)+press*.24+.11*edge;
	} else {
		color*=.86+.22*grit+.07*polish;
		color+=.063*edge*cool+.11*shines+.04*bounce;
	}
	ALBEDO=art_color(max(color,vec3(0.)));
}
