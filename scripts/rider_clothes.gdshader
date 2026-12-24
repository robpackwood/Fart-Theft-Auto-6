shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/skin_field.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/fibres.gdshaderinc"
uniform sampler2D hands_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool sports_jacket = false;
uniform vec3 pin;
uniform vec3 grip_start;
uniform sampler2D arm_skin:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D inkwork:filter_linear_mipmap_anisotropic,repeat_disable;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D dial_tile : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D knit_tile : filter_linear_mipmap_anisotropic, repeat_enable;
#endif
OBJECT_VALUE vec4 complexion : source_color = vec4(0.84,0.623,0.518,1);
OBJECT_VALUE vec4 garment_tint : source_color = vec4(0.412,0.18,0.526,1);
OBJECT_VALUE vec2 controls = vec2(0);
OBJECT_VALUE int driver_fit = 0;
OBJECT_VALUE float tailoring = .0;
varying vec3 rest;

// Align a vector with a new bone direction without introducing twist.
// The forearm takes up wheel rotation gradually near the hand.
vec3 swing(vec3 v,vec3 from,vec3 to){
	vec3 a=normalize(from);
	vec3 b=normalize(to);
	vec3 k=cross(a,b);
	return v+cross(k,v)+cross(k,cross(k,v))/max(.01,1.+dot(a,b));
}

vec3 steer(vec3 v,float c,float s){
	vec3 axis=vec3(0.,sin(.362),cos(.362));
	return v*c+cross(axis,v)*s+axis*dot(axis,v)*(1.-c);
}

// See Riders.joint. Use the same lengths for the solved pose at
// every wheel angle, even when the two elbows travel opposite ways.
vec3 elbow(vec3 a,vec3 w,float side){
	float dist=distance(a,w);
	vec3 u=(w-a)/dist;
	float ahead=(.282*.282-.252*.252+dist*dist)/(2.*dist);
	vec3 pole=vec3(.454*side,-1.,0.);
	pole=normalize(pole-u*dot(u,pole));
	return a+u*ahead+pole*sqrt(max(0.,.282*.282-ahead*ahead));
}

void vertex() {
	rest=VERTEX;
	int part=int(UV.x+.5);
	bool arm=part==13 || (part>=16 && part<=18);
	bool watch=(part==4 || part==5 || part==12) && UV.y==1.;
	bool fixed_belt=part==12 && UV.y==0.;
	if(part==17 || part==1){
		// Ease the cap into the seam below the clavicle, including the
		// seated passenger's lowered arm. Keep the hand anchors fixed.
		float cap=smoothstep(-.159,-.024,rest.y);
		VERTEX.y-=cap*(.025+.005*tailoring);
		VERTEX.x*=1.-cap*(.044+.045*tailoring);
	}else if(part>=19){
		float fitted=smoothstep(-.476,-.31,rest.y)*(1.-smoothstep(-.112,-.046,rest.y));
		VERTEX.x*=1.-tailoring*(.046+.072*fitted)*smoothstep(.066,.147,abs(rest.x));
		float gathered=exp(-pow(abs(rest.y+.185)*11.8,2.));
		float easing=.721+.279*exp(-pow(abs(abs(rest.x)-.078)*21.,2.));
		VERTEX.z-=tailoring*.037*easing*gathered*(1.-smoothstep(-.061,.019,rest.z));
	}
	float c=cos(controls.x);
	float s=sin(controls.x);
	if(part==15 || watch || (part==13 && UV.y==1.)){
		VERTEX=pin+steer(VERTEX-pin,c,s);
		NORMAL=steer(NORMAL,c,s);
	}else if(arm){
		float side=sign(VERTEX.x);
		vec3 a=vec3((driver_fit==2?.148:.169)*side,-.097,.008);
		vec3 offset=vec3(side*grip_start.x,grip_start.yz);
		vec3 w=pin+offset;
		vec3 b=elbow(a,w,side);
		vec3 target=pin+steer(offset,c,s);
		vec3 raised=a+vec3(0.,0.,controls.y);
		vec3 e=elbow(raised,target,side);
		vec3 upper=raised+swing(VERTEX-a,b-a,e-raised);
		vec3 lower=e+swing(VERTEX-b,w-b,target-e);
		float t=smoothstep(.228,.332,UV.y);
		float twist=smoothstep(.338,.506,UV.y);
		vec3 at=mix(upper,lower,t);
		vec3 axis=mix(swing(NORMAL,b-a,e-raised),swing(NORMAL,w-b,target-e),t);
		VERTEX=mix(at,pin+steer(VERTEX-pin,c,s),twist);
		NORMAL=normalize(mix(axis,steer(NORMAL,c,s),twist));
	}else if(!fixed_belt){
		VERTEX.z+=controls.y*smoothstep(-.30,-.091,rest.y);
	}
}

float mark(float edge,float aa){
	return 1.-smoothstep(-aa,aa,edge);
}

#include "res://scripts/watch.gdshaderinc"

void fragment() {
	int part = int(UV.x+0.5);
	vec3 base = art_color(COLOR.rgb);
	float rough = 0.62;
	float foil = 0.0;
	if(part>=19){
		vec2 coord=vec2(rest.x+.418*rest.z,rest.y-.249*abs(rest.x));
		vec3 relief=texture(rumple,coord*vec2(3.02,2.89)).rgb-vec3(.513,.5,.499);
		float grain=textile(rest).x;
		float pixel=max(length(dFdx(VERTEX)),length(dFdy(VERTEX)));
		float near=1.-smoothstep(.0004,.00267,pixel);
		float rib=cos(atan(rest.x,-rest.z+.0001)*116.)*near;
		float height=relief.r*.381;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 knit=texture(knit_tile,coord*vec2(5.25,4.67)).rgb-.5;
		height+=.107*(knit.y+knit.z)*near;
		grain+=.78*knit.r*near;
#endif
		if(part==19 || part==20 || part==21 || part==22){
			vec3 dye=garment_tint.rgb;
			if(UV.y==1. && part==19){
				vec2 warp=rest.xy+vec2(.21*rest.z,1.51);
				dye=flannel_dye(dye,art_color(vec3(.08,.098,.127)),art_color(vec3(.95,.908,.815)),
					warp,93.,.236068,1.-smoothstep(.013,.032,pixel));
			}
			if(part==20){
				grain+=.163*rib;
				height+=.047*rib;
				dye*=.865;
			}
			if(part==21)dye*=.811+.431*near*sin(rest.y*1325.);
			if(part==22)dye*=.748;
			// Darken the cloth where the collar curves in under the
			// jaw. Keep the lapels and zipper separate from that shadow.
			float shade=(1.-smoothstep(-.081,-.033,rest.y)*.49)*(1.-.24*smoothstep(.096,.148,rest.z));
			base=dye*COLOR.rgb*shade*(1.+.711*grain+.472*relief.r);
			rough=UV.y==2. ? .612+.149*grain:.772+.164*grain;
		}else if(part==24 || part==25){
			float tooth=part==25?.5+.5*near*cos(rest.y*1761.):.93;
			base*=.49+.51*tooth;
			height=.036*tooth;
			foil=.78;
			rough=.36;
		}else if(part>=26){
			float along=rest.y+rest.x*(part==26?-.779:.779);
			float across=rest.x+rest.y*(part==26?.72:-.72);
			float web=sin(along*2811.)*sin(across*2224.)*near;
			height=.054*web;
			base*=.938+.86*grain+.188*web;
			rough=.517+.083*web;
		}else{
			base*=.96+.443*grain+.12*rib;
			rough=.78;
		}
		NORMAL=apply_skin_relief(VERTEX,NORMAL,height);
	}else if(part>=16 && part<=18){
		float edge=part==16?(driver_fit==2?.136:.188)-UV.y:.462-UV.y;
		float turn=atan(UV2.x,UV2.y+.00001);
		float run=turn*.062;
		vec2 woven=vec2(run,UV.y);
		float texel=max(length(dFdx(VERTEX)),length(dFdy(VERTEX)));
		float near=1.-smoothstep(.0004,.0026,texel);
		float thread=sin(run*1490.)*near;
		float stitch=(1.-smoothstep(.00053,.0014,abs(abs(edge-.011)-.0022)))*near;
		vec3 fabric=texture(rumple,woven*vec2(3.2,2.96)).rgb-vec3(.513,.5,.499);
		float height=.24*fabric.r;
		float grain=textile(rest).x;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 yarn=texture(knit_tile,woven*vec2(5.1,4.47)).rgb-vec3(.5);
		grain+=yarn.x*near;
		height+=.104*(yarn.y+yarn.z)*near;
#endif
		vec3 dye=garment_tint.rgb;
		if(part==18){
			dye=mix(art_color(vec3(.064,.072,.104)),dye,.45);
			float rib=cos(turn*72.);
			height+=rib*.076*near;
			grain+=.154*rib*near;
		}
		float welting=1.-smoothstep(.0,.0036,abs(edge-.005));
		float shade=1.+.56*grain+.42*fabric.r-.19*welting+stitch*(.32+.15*thread);
		base=dye*max(.18,shade)*COLOR.a*1.25;
		NORMAL=apply_skin_relief(VERTEX,NORMAL,height+.082*stitch-.12*welting);
		rough=clamp(.759+.13*grain,.52,.96);
	} else if (part==1 || part==2 || part==11) {
		float relief = dress_surface(rest,VERTEX,NORMAL,false,part!=11);
		if (part!=11) { base = garment_tint.rgb; }
		if (part==1 && sports_jacket) {
			float seam = abs(abs(UV2.y)-0.251);
			float width = clamp(0.5*fwidth(UV2.y),0.001,0.32);
			float stripes = 1.0-smoothstep(0.104-width,0.104+width,seam);
			base = mix(base,art_color(vec3(0.92,0.878,0.75)),stripes);
		}
		if (part==2 && rest.z<0.0) {
			float fold = abs(rest.x);
			float opening = smoothstep(-0.006,0.003,rest.y+0.151-fold*1.34);
			base = mix(base,art_color(vec3(0.87,0.839,0.73)),opening);
			float teeth = (1.0-smoothstep(0.003,0.005,fold))*(1.0-smoothstep(-0.175,-0.152,rest.y));
			base = mix(base,art_color(vec3(0.82,0.75,0.61)),teeth);
		}
		float wrinkle = 1.0+0.063*sin(rest.y*92.0+sin(rest.z*24.0+rest.x*16.0)*3.0);
		vec2 bolt=vec2(rest.x+.47*rest.z,rest.y-.33*abs(rest.x));
		vec3 pleats=texture(rumple,bolt*vec2(1.88,2.29)).rgb;
		base *= wrinkle*(.98+relief+.317*(pleats.r-.513)+.075*(pleats.b-.499));
		rough = 0.76;
	} else if (part==15) {
		vec3 palm=texture(hands_map,UV2).rgb;
		vec3 skin=skin_field(rest,.37);
		float grain=skin.b;
		NORMAL=apply_skin_relief(VERTEX,NORMAL,grain);
		vec3 tint=palm/max(art_color(vec3(.851,.624,.517)),vec3(.018));
		vec3 pressure=mix(vec3(1.),clamp(tint,vec3(.54),vec3(1.28)),.721*COLOR.a);
		base=complexion.rgb*skin_tint(skin,.98)*pressure*mix(.98,.167+.843*UV.y+.112*grain,COLOR.a);
		rough=.622-.084*UV.y;
	} else if (part==13) {
		vec3 skin=skin_field(rest,.37);
		float at=min(.511,UV.y);
		float arc=atan(UV2.x,UV2.y+.00001);
		vec2 uv=vec2(arc*.042,at);
		vec4 hair=texture(arm_skin,uv*7.3);
		vec4 marks=texture(arm_skin,uv*2.58+.37);
		float pitch=max(length(dFdx(VERTEX)),length(dFdy(VERTEX)));
		float close=1.-smoothstep(.00043,.002,pitch);
		float pore=hair.b-.5;
		float elbow_warm=exp(-pow(abs(at-.28)*24.,2.));
		float folded=exp(-pow(abs(at-.277-.009*UV2.x)*244.,2.))*smoothstep(.37,.88,UV2.y);
		float tone=.123*pore+.12*(marks.b-.5)-.067*hair.a-.125*folded;
		float under=1.-smoothstep(.0,.04,at-(driver_fit==2?.123:.173));
		float clutch=smoothstep(.452,.507,at);
		float tendon=sin(uv.x*76.-at*13.-sin(at*31.));
		vec3 veins=vec3(-.056,.01,.021)*smoothstep(.264,.457,at)*exp(-tendon*tendon*27.);
		vec3 warmth=vec3(.05,-.057,-.072)*elbow_warm;
		if(driver_fit==1){
			vec2 cell=vec2(uv.x*237.,uv.y*121.+uv.x*83.);
			vec2 brush=fract(cell)-.5;
			float noise=fract(sin(dot(floor(cell),vec2(7.27,21.71)))*755.7);
			float x=brush.x-.38*(noise-.5)+brush.y*(noise-.42)+.26*brush.y*brush.y;
			tone-=.31*close*(1.-smoothstep(.012,.061+pitch*115.,abs(x)))*
				(1.-smoothstep(.04,.46,abs(brush.y)))*smoothstep(.36,.76,noise);
		}else if(driver_fit==2 && rest.x<0.){
			vec2 ink=vec2(.5+(arc-1.57+.26)*.282,(at-.114)*6.52);
			tone-=.64*texture(inkwork,ink).a*smoothstep(.0,.032,ink.y)*(1.-smoothstep(.91,.99,ink.y));
		}
		base=complexion.rgb*skin_tint(skin,1.)*COLOR.a*1.25;
		base*=mix(1.+tone+veins+warmth-.25*under,vec3(.98),clutch);
		NORMAL=apply_skin_relief(VERTEX,NORMAL,skin.b+.43*pore-.33*folded);
		rough = 0.53;
	} else if (part==5) {
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		base=art_color(watch_dial(UV2,ray));
		rough=.166;
		foil=.37;
	} else if (part==4) {
		foil = 0.65;
		rough = 0.24;
	} else if (part==14 || part==7) {
		float rib = 46.0*atan(UV2.y,UV2.x+0.00001);
		base *= 0.98+cos(rib)*0.17*(1.0-smoothstep(1.0,3.0,fwidth(rib)));
	} else if (part==12) {
		float tape = abs(UV2.x);
		float stitch = (1.0-smoothstep(0.04,0.11,abs(tape-0.8)));
		base *= 0.94+stitch*0.82+textile(rest).x*0.66;
		rough = 0.47;
	}
	float light = smoothstep(-0.37,-0.064,rest.y);
	// The torso is in the footwell shadow. Arms reach up to the wheel.
	bool exposed = part==13 || part==15;
	ALBEDO = base*mix(exposed?.91:.48,1.,light);
	METALLIC = foil;
	ROUGHNESS = rough;
	EMISSION = base*(0.052+foil*0.18);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	if(exposed){
		float response;
		EMISSION+=skin_light(ALBEDO,NORMAL,VIEW,mat3(VIEW_MATRIX),clamp(gas_sun.w,.0,1.),response);
		ALBEDO*=response;
	}else EMISSION+=street_bounce(ALBEDO,NORMAL,VIEW,mat3(VIEW_MATRIX),0.,0.)*.68;
#endif
}
