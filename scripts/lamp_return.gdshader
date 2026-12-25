shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"

#include "res://scripts/ground_weather.gdshaderinc"
#include "res://scripts/traffic_wear.gdshaderinc"
#include "res://scripts/rain_contact.gdshaderinc"
#include "res://scripts/vehicle_road_light.gdshaderinc"
uniform sampler2D street_depth : hint_depth_texture,filter_nearest,repeat_disable;
varying flat vec3 grade;
varying flat vec3 normal;
varying flat vec3 outwards;
varying flat vec3 sight;
varying flat vec3 glow;
varying flat vec4 reach;
varying flat vec4 light;

void vertex(){
	vec3 emitter=MODEL_MATRIX[3].xyz;
	normal=normalize(MODEL_MATRIX[1].xyz);
	outwards=normalize(MODEL_MATRIX[2].xyz);
	// Type, power, height above the local road plane, residual water.
	light=INSTANCE_CUSTOM;
	float height=light.b;
	grade=emitter-normal*height;
	vec3 path=CAMERA_POSITION_WORLD-grade;
	float eye=max(.035,dot(path,normal));
	path-=normal*dot(path,normal);
	float d=length(path);
	sight=d>.001?path/d:outwards;
	vec3 side=cross(normal,sight);
	float dot_view=dot(sight,outwards);
	float focus=height/(height+eye);
	float hit=d*focus;
	float angle=eye/max(eye+.01,d);
	float grazing=1.-smoothstep(.18,.83,angle);
	float facing=smoothstep(.025,.68,dot_view);
	float fresnel=light.w*light.w*(.38+.62*grazing);
	// The polished lobe narrows at steep angles. Size it in metres so
	// the peak remains directly below the reflected filament.
	float half_length=min(6.8,.46+(.114+.099*grazing)*d)*min(1.,2.8/eye);
	float half_width=.139+.005*d+.072*(1.-light.a);
	reach=vec4(hit,max(.24,half_length),half_width,facing*fresnel);
	bool red=light.r>.5 && light.r<1.5;
	bool amber=light.r>2.5 && light.r<3.5;
	bool warm=light.r>3.5;
	vec3 tint=red?vec3(1.,.132,.093):(amber?vec3(1.,.56,.092):(warm?vec3(1.,.879,.654):vec3(.851,.924,1.)));
	float fade=(1.-smoothstep(27.,46.,d))*(1.-smoothstep(7.,15.,eye));
	glow=art_color(tint)*light.g*fade*exp(-d*(.007+.032*gas_front.z));
	// One small depth volume covers the rough reflection and diffuse
	// spill near the bumper. Clip to the actual road in the fragment.
	float span=min(27.,hit+reach.y*1.6);
	float far_edge=reach.w>.0001?max(3.,span):3.;
	float across=max(1.32,2.32-dot_view*dot_view);
	vec3 point=grade+side*across*VERTEX.x*2.+sight*mix(-2.3,far_edge,VERTEX.z+.5)+normal*VERTEX.y*.57;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(point,1.);
}

void fragment(){
	float raw=textureLod(street_depth,SCREEN_UV,0.).r;
	vec3 ndc=vec3(SCREEN_UV*2.-1.,mix(CLIP_SPACE_FAR,1.,raw));
	vec4 eye=INV_PROJECTION_MATRIX*vec4(ndc,1.);
	vec3 point=(INV_VIEW_MATRIX*vec4(eye.xyz/max(.00001,eye.w),1.)).xyz;
	vec3 delta=point-grade;
	float height=dot(delta,normal);
	vec3 dx=dFdx(point);
	vec3 dy=dFdy(point);
	vec3 n=cross(dx,dy);
	float flatness=abs(dot(normal,n))/max(.00000001,length(n));
	// Paint and paving sit just above the road. The old 22 cm band also
	// accepted tyre treads, kerbs and low trim as wet asphalt. Allow a
	// little more grade error where a bridge rolls into a different pitch.
	float grade_allowance=.026*smoothstep(.0002,.009,1.-abs(normal.y));
	float receiving=smoothstep(.90,.985,flatness)
		*(1.-smoothstep(.021,.049+grade_allowance,abs(height)));
	float outward=dot(delta,outwards);
	if(receiving<.001 || outward<-.26){discard;}
	float fade=smoothstep(-.21,.28,outward);
	delta-=normal*height;
	float side=dot(cross(normal,sight),delta);
	float along=dot(delta,sight)-reach.x;
	float power=receiving*fade*road_light(point,delta,normal,sight,outwards,outward,side,along,reach,light.a,dx.xz,dy.xz);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	power=.774*pow(power/(1.+power),.791);
#endif
	ALBEDO=glow*power;
	ALPHA=1.;
}
