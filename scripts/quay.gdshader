shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/stone_finish.gdshaderinc"
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D shore_life : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D stone : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool storm=false;
varying vec3 at;
varying vec3 axis;
varying flat float post;

void vertex(){
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// Only the bridge end posts are based above the slab.
	post=float(MODEL_MATRIX[3].y>.01);
	axis=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment(){
	bool top=abs(axis.y)>.6;
	bool side=abs(axis.x)>.65;
	vec2 plane=top?at.xz:vec2(side?at.z:at.x,at.y);
	// Match the scanned courses on the opposite bank. Keep the salt,
	// mineral grain and seepage continuous through successive bays.
	vec2 uv=plane*vec2(.284,-.317);
	vec2 dx=dFdx(plane),dy=dFdy(plane);
	vec3 blocks=texture(stone,uv).rgb;
	vec3 slope=texture(relief,uv).rgb*2.-1.;
	vec3 leak=textureGrad(runoff_map,plane*vec2(.481,.204),dx*vec2(.481,.204),dy*vec2(.481,.204)).rgb;
	float grain=dot(blocks,vec3(.23,.63,.14));
	float line=at.y+.49*(grain-.29)+.28*(leak.b-.5)+.048*sin(plane.x*2.3);
	float algae=1.-smoothstep(-2.563,-1.92,line);
	float damp=1.-smoothstep(-2.45,-1.51,line-.33*leak.r);
	float wet=max(storm?.72:.0,damp);
	float rough=.813;
	float bump=.0;
	vec3 paint=art_color(vec3(.659,.624,.562));
	paint*=clamp(.416+2.12*grain+.59*(blocks-vec3(grain)),vec3(.27),vec3(1.59));
	paint=stone_finish(paint,plane,dx,dy,vec2(.48,.62),1.,.832,.94,wet,.803,bump,rough);
	paint*=mix(vec3(1.),vec3(.29,.46,.34),algae);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 tidal=texture(shore_life,plane*.749).rgb;
	float colony=damp*(1.-post);
	bump+=colony*.0042*(tidal.r+.54*tidal.b);
	paint*=1.+colony*(tidal.b-.5)*.58;
	paint=mix(paint,art_color(vec3(.58,.49,.378)),colony*(.45*tidal.g+.54*tidal.r));
#endif
	paint*=1.-.19*wet-.23*leak.r*leak.g;
	if(post>.5){
		paint=art_color(vec3(.188,.271,.341))*(.86+.35*grain)+.058*max(axis.y,.0);
		rough=.59;
	}
	ALBEDO=paint;
	EMISSION=paint*.058;
	METALLIC=post*.48;
	ROUGHNESS=clamp(rough-(storm?.22:.0)-.194*damp,.17,.91);
	// The box tangents reverse on the seaward faces. Resolve the two
	// map channels along the projected axes before adding fine relief.
	vec3 tangent=side && !top?vec3(0.,0.,1.):vec3(1.,0.,0.);
	vec3 up=top?vec3(0.,0.,1.):vec3(0.,1.,0.);
	vec3 mapped=tangent*slope.x+up*slope.y;
	mapped-=dot(mapped,axis)*axis;
	vec3 base=normalize(NORMAL+mat3(VIEW_MATRIX)*mapped*(.642-.449*post));
	vec3 u=dFdx(VERTEX),v=dFdy(VERTEX);
	vec3 a=cross(v,base),b=cross(base,u);
	float det=dot(u,a);
	NORMAL=normalize(base-sign(det)*(a*dFdx(bump)+b*dFdy(bump))/max(.00000001,abs(det)));
}
