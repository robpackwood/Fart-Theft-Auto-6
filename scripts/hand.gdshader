shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://scripts/skin_field.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D palm : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D pores : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 complexion : source_color = vec4(.85,.624,.517,1.);
uniform bool bare_arm=false;
uniform float wetness;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
global uniform vec4 gas_sun;
#include "res://scripts/street_reflection.gdshaderinc"
#endif
OBJECT_VALUE float grip = 0.;
OBJECT_VALUE float high_five = 0.;
varying float shade;
varying vec3 bind_point;

vec3 slope(vec2 enc) {
	vec2 v=enc*2.-1.;
	vec3 n=vec3(v,1.-abs(v.x)-abs(v.y));
	n.xy-=clamp(-n.z,0.,1.)*sign(n.xy);
	return normalize(n);
}

void vertex() {
	// The three samples use the same topology. Surface normals and contact
	// shadows follow the knuckles as they curl under the palm.
	float curl=clamp(grip*2.,0.,1.);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// At rest the little and ring fingers curl in further than the index.
	// Fade the offset out before a hand closes on an object or another palm.
	float loose=(1.-smoothstep(0.,.42,grip))*(1.-high_five);
	curl+=loose*(.13+.18*smoothstep(-.026,.024,VERTEX.z));
#endif
	float tuck=clamp(grip*2.-1.,0.,1.);
	bind_point=VERTEX;
	vec4 p=mix(mix(vec4(VERTEX,UV2.x),CUSTOM0,curl),CUSTOM1,tuck);
	VERTEX=p.xyz;
	if(high_five>.0){
		// Uncurl the fingertips, abduct the thumb and spread the digits
		// from the knuckle line. Flatten the pads at palm contact.
		float l=-p.y;
		float t=smoothstep(.068,.159,l);
		float thumb=smoothstep(.018,.027,p.x)*(1.-smoothstep(-.034,-.02,p.z))
			*(1.-smoothstep(.09,.119,l));
		float little=smoothstep(.013,.027,p.z);
		float spread=(p.z+.003)*t*.51-.023*thumb*smoothstep(.025,.098,l);
		float press=p.x-.016*t-.012*little*smoothstep(.078,.118,l);
		float flatten=smoothstep(.0,.037,l)*high_five;
		VERTEX.x=mix(p.x,min(.016,press-.017*thumb),flatten);
		VERTEX.z+=spread*high_five;
		VERTEX.y-=high_five*(t*.008+little*.013*smoothstep(.081,.121,l));
	}
	shade=p.w;
	NORMAL=normalize(mix(mix(NORMAL,slope(CUSTOM2.xy),curl),slope(CUSTOM2.zw),tuck));
	if(bare_arm){
		// The hand and the terminal forearm share the same ellipse in
		// wrist space. Curl the open rim back inside the skinned socket.
		float y=bind_point.y;
		float blend=smoothstep(-.041,-.004,y);
		vec2 section=vec2(.0224,.029);
		vec2 unit=(bind_point.xz-vec2(.003,-.001))/section;
		unit/=max(.00001,length(unit));
		float rim=1.006-.62*smoothstep(.0,.019,y);
		VERTEX.xz=mix(VERTEX.xz,unit*section*rim,blend);
		VERTEX.y=mix(VERTEX.y,y,blend)-.67*max(.0,y-.006);
		vec3 radial=normalize(vec3(unit.x*section.y,.0,unit.y*section.x));
		NORMAL=normalize(mix(NORMAL,radial,blend));
	}
}

void fragment() {
	vec3 skin=texture(palm,UV).rgb;
	vec4 grain=texture(pores,UV*4.91);
	float fine=1.-smoothstep(.00035,.00158,max(length(dFdx(VERTEX)),length(dFdy(VERTEX))));
	vec3 ridges=(texture(pores,UV*15.712+.273).rgb-.5)*fine;
	float crease=grain.b-.5+.8*ridges.b;
	float joint=UV2.y;
	skin*=mix(vec3(.974,.956,.936),vec3(.996,.881,.843),joint);
	skin*=1.+.18*crease;
	float near_cuff=smoothstep(-.022,.01,bind_point.y);
	skin*=shade*(1.-(bare_arm?.08:.41)*near_cuff);
	if(bare_arm){
		// Match the arm under the wrist. Keep the original nail, knuckle
		// and palm colour changes beyond the heel of the hand.
		skin*=complexion.rgb*vec3(.99,1.089,1.195)/art_color(vec3(.85,.624,.517));
		float join=smoothstep(-.068,-.005,bind_point.y);
		skin=mix(skin,complexion.rgb*art_color(vec3(.943,.951,.96)+.108*crease)*.949,join);
	}
	vec3 field=skin_field(bind_point,.37);
	skin*=skin_tint(field,.84);
	NORMAL=apply_skin_relief(VERTEX,NORMAL,field.b);
	ALBEDO=skin;
	EMISSION=skin*art_color(vec3(.241,.195,.144));
	ROUGHNESS=.61+.17*crease-.18*wetness;
	SPECULAR=.25;
	// The bend changes the tangent frame and the right palm is mirrored.
	// Recover the two surface directions from the posed hand itself.
	vec2 du=dFdx(UV),dv=dFdy(UV);
	vec3 a=cross(dFdy(VERTEX),NORMAL),b=cross(NORMAL,dFdx(VERTEX));
	vec3 t=a*du.x+b*dv.x, v=a*du.y+b*dv.y;
	vec2 ripple=(grain.rg-.5)*.4+ridges.rg*.214;
	float magnitude=max(length(t),length(v));
	if(magnitude>1.e-9)NORMAL=normalize(NORMAL+(t*ripple.x+v*ripple.y)/magnitude);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	if(bare_arm){
		float response;
		float sun=clamp(gas_sun.w,.0,1.);
		EMISSION=skin*vec3(.085,.077,.072);
		EMISSION+=skin_light(skin,NORMAL,VIEW,mat3(VIEW_MATRIX),sun,response);
		EMISSION+=street_reflection(NORMAL,VIEW,mat3(VIEW_MATRIX),sun,wetness)*.61;
		ALBEDO*=response;
	}else{
		float sky=max(.0,dot(NORMAL,mat3(VIEW_MATRIX)*normalize(vec3(-.66,.71,.34))));
		float warm=max(.0,dot(NORMAL,mat3(VIEW_MATRIX)*normalize(vec3(.74,.39,.59))));
		EMISSION+=skin*(vec3(1.,.945,.893)*.37*sky+vec3(1.,.74,.555)*.24*warm)*(.26+.74*gas_sun.w);
	}
#endif
}
void light() {
	vec3 n=normalize(NORMAL);
	float cosine=dot(n,LIGHT);
	vec3 scatter=bare_arm?vec3(.345,.226,.185):vec3(.41,.245,.23);
	vec3 diffuse=max(vec3(0.),(vec3(cosine)+scatter)/(1.+scatter))*(bare_arm?.75:.73);
	vec3 incident=LIGHT_COLOR*ATTENUATION/PI;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	DIFFUSE_LIGHT+=ALBEDO*incident*diffuse;
#else
	DIFFUSE_LIGHT+=incident*diffuse;
#endif
	float facing=max(.0,dot(n,normalize(LIGHT+VIEW)));
	SPECULAR_LIGHT+=incident*pow(facing,71.)*.123*max(.0,cosine)*(1.-ROUGHNESS);
}
