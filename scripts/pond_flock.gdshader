shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
uniform sampler2D plumage : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool adult=false;
// X and Y are phase and effort, Z the call, W the song's head turn.
OBJECT_VALUE vec4 step_pose=vec4(0.);
OBJECT_VALUE vec3 coat=vec3(.0);
varying vec3 skin;
varying float patch;

vec2 roll(vec2 p,float r){
	float c=cos(r),s=sin(r);
	return vec2(p.x*c-p.y*s,p.x*s+p.y*c);
}

void vertex(){
	skin=VERTEX;
	float stride=step_pose.x;
	float pace=step_pose.y;
	float peep=step_pose.z;
	float yaw=step_pose.w;
	float tag=floor(UV2.x*.1);
	patch=UV2.x-10.*tag;
	if(tag>.5 && tag<2.5){
		if(tag>1.5){
			vec2 hinge=adult?vec2(.212,.218):vec2(.114,.188);
			VERTEX.xy=hinge+roll(VERTEX.xy-hinge,-peep*.38);
			NORMAL.xy=roll(NORMAL.xy,-peep*.38);
		}
		vec3 pivot=adult?vec3(.143,.185,0.):vec3(.055,.158,0.);
		vec3 p=VERTEX-pivot;
		float pitch=.069*sin(stride*2.+.5)*pace+peep*.316;
		p.xy=roll(p.xy,pitch);
		p.xz=roll(p.xz,yaw);
		VERTEX=p+pivot;
		NORMAL.xy=roll(NORMAL.xy,pitch);
		NORMAL.xz=roll(NORMAL.xz,yaw);
	}else if(tag>2.5 && tag<4.5){
		float s=2.*(tag-3.5);
		vec2 pivot=adult?vec2(.145,s*.089):vec2(.137,s*.062);
		float lift=s*(.027*pace*cos(stride)+peep*.69);
		VERTEX.zy=pivot.yx+roll(VERTEX.zy-pivot.yx,lift);
		NORMAL.zy=roll(NORMAL.zy,lift);
	}else if(tag>4.5 && tag<6.5){
		float s=2.*(tag-5.5);
		float leg=.73*s*cos(stride)*pace;
		vec2 pivot=vec2(-.036,.08);
		VERTEX.xy=pivot+roll(VERTEX.xy-pivot,leg);
		VERTEX.y+=max(.0,s*sin(stride))*.039*pace;
		NORMAL.xy=roll(NORMAL.xy,leg);
	}else if(tag>6.5){
		float wag=.16*sin(stride)*pace+.19*peep;
		vec2 pivot=vec2(-.111,.0);
		VERTEX.xz=pivot+roll(VERTEX.xz-pivot,wag);
		NORMAL.xz=roll(NORMAL.xz,wag);
	}
}

void fragment(){
	vec3 axis=abs(skin);
	vec2 uv=vec2(skin.x+skin.z*.48,skin.y-.378*axis.z);
	vec3 nap=texture(plumage,uv*vec2(4.17,3.11)).rgb-vec3(.5,.57,.601);
	float glow=1.-clamp(dot(NORMAL,VIEW),.0,1.);
	vec3 paint=art_color(COLOR.rgb);
	bool eye=abs(patch-1.)<.5;
	bool spark=abs(patch-5.)<.5;
	bool horn=abs(patch-2.)<.5;
	if(!eye&&!horn&&!spark){
		if(!adult){
			float cap=smoothstep(.236,.276,skin.y)+smoothstep(.066,.145,-skin.x);
			paint*=mix(vec3(.84,.67,.51),vec3(1.08,1.12,1.05),coat.y);
			paint*=1.-.36*coat.r*min(1.,cap);
			paint*=1.+nap.r*.73+nap.g*.35;
		}else{
			paint*=1.+nap.r*.36+nap.g*.37+nap.b*.26;
			if(abs(patch-4.)<.5)paint*=mix(vec3(.67,1.12,1.39),vec3(1.69,.82,2.63),glow);
		}
		BACKLIGHT=paint*.19;
		RIM=.25;
		RIM_TINT=.86;
	}
	ALBEDO=paint;
	EMISSION=paint*(spark?.93:.071);
	SPECULAR=eye?.81:(horn?.34:.26);
	float hood=adult?1.-step(.5,abs(patch-4.)):0.;
	ROUGHNESS=eye?.13:horn?.41:.81-.146*nap.r-.33*hood;
	CLEARCOAT=eye?.51:.076*hood;
}
