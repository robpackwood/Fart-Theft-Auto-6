shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/glass_finish.gdshaderinc"
#include "res://scripts/coastal_reflection.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"

global uniform vec4 gas_sun;
uniform bool wet=false;
#ifdef CLEAR_PANE
uniform float reveal=1.;
#endif
uniform sampler2D walnut:repeat_enable,filter_linear_mipmap_anisotropic;
OBJECT_VALUE int residence=0;
#include "res://scripts/window_sets.gdshaderinc"
OBJECT_VALUE float doorway_bay=-1.;
varying vec3 doorway_view;
OBJECT_VALUE vec4 paint:source_color=vec4(.103,.158,.212,1.);
OBJECT_VALUE vec4 accent:source_color=vec4(.892,.787,.48,1.);
varying vec3 local;
varying vec3 street_at;
varying vec3 axis;

varying flat float part;
varying float exposure;
varying vec3 dye;

void vertex(){
	local=VERTEX;
	street_at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(NORMAL);
	doorway_view=transpose(mat3(MODEL_MATRIX))*(CAMERA_POSITION_WORLD-street_at);
	part=UV.x;
#ifdef CLEAR_PANE
	if(part!=5.)VERTEX=vec3(0.);
#endif
	exposure=UV.y;
	dye=part==7.?paint.rgb:part==8.?accent.rgb:art_color(COLOR.rgb);
}

void fragment(){
	// Only the nearest swing door has a second, clear draw. Cut the
	// solid core back to just under the rubber bead on both faces.
#ifdef CLEAR_FRAME
	if(part==5. || (abs(local.z)<.036 && abs(abs(local.x-.81)-.355)<.341 && abs(local.y-1.31)<.58))discard;
#endif
	vec3 n=normalize(NORMAL);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float rim=pow(1.-clamp(dot(n,normalize(VIEW)),.0,1.),2.);
	float sun=pow(max(.0,dot(normalize(gas_sun.xyz),ray)),110.)*gas_sun.w;
	float pixel=length(fwidth(local));
	float fine=1.-smoothstep(.006,.026,pixel);
	float power=city_supply(street_at);
	AO=exposure;
	if(part==5.){
		vec2 pane=vec2(abs(local.x-.81)-.355,local.y-1.31);
		vec2 edge=vec2(.344,.59)-abs(pane);
		if(residence>0){
			pane=vec2(abs(local.x-.81)-.27,local.y-1.484);
			edge=vec2(.245,.353)-abs(pane);
		}
		float rain=wet && local.z>.0?1.:0.;
		vec3 film=glass_condition(local.xy,edge,rain,length(VERTEX));
		ray.xz+=vec2(film.x,film.x*.28);
		bool night=gas_sun.w<.04;
		vec3 glass=art_color(coastal_glass(street_at,ray,!night&&gas_sun.w<.67,night,wet));
		float aa=max(.001,fwidth(local.y));
		float stripe=abs(abs(pane.y-.038)-.033);
		float etch=(1.-smoothstep(.003-aa,.009+aa,stripe))*fine;
		// Brass diamond in the break between two acid-etched pinstripes.
		float badge=abs(pane.x)+abs(pane.y-.038);
		float seal=(1.-smoothstep(.006,.011+aa,abs(badge-.068)))*fine;
		etch*=smoothstep(.078,.086,abs(pane.x));
		if(residence>0){
			etch=0.;
			seal=0.;
		}
		float reflection=clamp(.617+rim*.42,.0,1.);
		vec3 print_ink=vec3(.92,.67,.26)*seal+vec3(.57,.68,.64)*etch;
		vec3 tint=mix(vec3(.41,.21,.077),dye*1.36,gas_sun.w);
		// The swinging leaf looks into the matching stock room. Leave the
		// reverse face frosted and fade the view as the door turns edge-on.
		if (doorway_bay>=0. && local.z>.054 && axis.z>.92) {
			vec2 slope=clamp(doorway_view.xy/max(doorway_view.z,.23),vec2(-1.),vec2(1.));
			vec2 uv=vec2(.5,.488)+vec2((local.x-.81)/4.,(local.y-1.31)/3.)-slope*vec2(.253,.337);
			float mip=max(pixel*.28,.0016);
			vec3 interior=window_layer(doorway_bay*2.,uv,mip,.0).rgb;
			float lit=night?.61:1.03;
			float face=smoothstep(.04,.52,doorway_view.z/max(.01,length(doorway_view)));
			tint=mix(tint,art_color(interior*vec3(.9,.97,.997))*lit,face);
			reflection=clamp((night?.21:.35)+rim*.6,.0,.93);
		}
		if(residence>0){
			float reed=residence==1?sin(pane.x*331.)*fine:0.;
			tint*=.832+.056*reed;
			reflection=clamp(reflection+.133+.054*reed,.0,1.);
		}
		if(local.z<.0){
			// Interior face is acid-etched and shielded from direct rain.
			glass=mix(glass,vec3(.23,.28,.31),.65);
			reflection=.19+.17*rim;
		}
		vec3 light=pane_finish(mix(tint,glass,reflection),film,glass);
		float inset=.47+.53*smoothstep(.0,.045,min(edge.x,edge.y));
		ALBEDO=(light*.26+print_ink*.78)*inset;
		EMISSION=(light*.83+print_ink*.48+vec3(sun*.44))*inset*mix(.031,1.,power);
		ROUGHNESS=(local.z<.0?.398:.143)+film.y*.33+etch*.38+seal*.18;
		SPECULAR=.54;
#ifdef CLEAR_PANE
		float ink=clamp(etch*.78+seal,.0,1.);
		float tint_alpha=clamp(.215+.382*rim+.14*film.y+ink,.0,1.);
		ALBEDO=mix(ALBEDO,(glass*.24+print_ink)*inset,reveal);
		EMISSION=mix(EMISSION,(glass*.81+print_ink*.59+vec3(sun*.43))*inset*mix(.031,1.,power),reveal);
		ALPHA=mix(1.,tint_alpha,reveal);
#endif
	}else{
		bool alloy=part==2. || part==4. || part==8.;
		float metal=alloy?.71:.137;
		float rough=alloy?.282:.396;
		float damp=wet && local.z>.0?.47+.53*axis.y:.0;
		vec2 plane=axis.y>.62?local.xz:vec2(axis.x>.56?local.z:local.x,local.y);
		vec3 hue=dye;
		if(residence>0 && (part==7. || part==8.)){
			// Vertical grain turns across the rails. Sample the same baked
			// walnut used for the interiors and retain the house colour.
			bool stile=abs(local.x-.81)>.589 || (local.y<.765 && local.y>.12);
			vec2 wood=(stile?plane.yx:plane)*vec2(.612,1.94);
			vec3 timber=texture(walnut,wood).rgb;
			float relief=timber.r-.378-.19*timber.g-.264*timber.b;
			hue*=1.+fine*relief*(residence==1?.675:.448);
			rough=.386+fine*(.142*timber.g+.098*timber.b);
			metal=.016;
		}else if(part==.0){
			rough=.729;
			metal=.015;
		}else if(part==3.){
			rough=.197;
			metal=.0;
		}else if(fine>.0){
			hue=metal_finish(hue,plane,.432,metal,fine,rough);
			if(part==4.){
				float theta=atan(local.x-1.34,local.z-.164);
				vec2 uv=vec2(theta*32.,(local.y-1.02)*1126.);
				float knurl=cos(uv.y+uv.x)*cos(uv.y-uv.x);
				float micro=1.-smoothstep(.00067,.0035,pixel);
				hue*=1.+.28*knurl*micro;
				rough+=.107+.057*knurl*micro;
			}
		}
		// Sky and pavement reflected in the rounded edges of the brass.
		vec3 reflection=mix(vec3(.072,.052,.029),vec3(.219,.328,.421),smoothstep(-.21,.37,ray.y));
		float skyline=pow(1.-min(1.,abs(ray.y-.57)),22.);
		vec3 sheen=(reflection+skyline*.345+sun*.593+rim*.166)*mix(vec3(1.),hue,.56);
		ALBEDO=hue*(.58+.42*exposure)*(1.-damp*.147);
		METALLIC=metal;
		ROUGHNESS=clamp(rough-.164*damp,.12,.843);
		SPECULAR=.371+metal*.19;
		EMISSION=(sheen*metal*.64+ALBEDO*(part==3.?1.64:.094))*mix(.047,1.,power);
	}
}
