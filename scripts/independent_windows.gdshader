shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/glass_finish.gdshaderinc"
#include "res://scripts/window_sets.gdshaderinc"
#include "res://scripts/street_display.gdshaderinc"
#include "res://scripts/coastal_reflection.gdshaderinc"

uniform sampler2D products:source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform float stock;
uniform bool night;
uniform bool wet;
OBJECT_VALUE vec4 enamel:source_color=vec4(.084,.169,.26,1.);
varying vec3 p;
varying vec3 at;
varying vec3 axis;
varying vec3 eye;
varying flat float part;
varying float exposure;
varying flat float power;

void vertex(){
	p=VERTEX;
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=NORMAL;
	eye=transpose(mat3(MODEL_MATRIX))*(CAMERA_POSITION_WORLD-at);
	part=UV.x;
	exposure=UV.y;
	power=city_supply(MODEL_MATRIX[3].xyz);
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment(){
	vec3 n=abs(axis);
	vec2 plane=n.y>max(n.x,n.z)?p.xz:vec2(n.z>n.x?p.x:p.z,p.y);
	vec2 dx=dFdx(p.xy),dy=dFdy(p.xy);
	float px=max(length(dx),length(dy));
	float detail=1.-smoothstep(.006,.047,px);
	float water=wet?.42+.58*max(.0,axis.y):.0;
	vec3 hue=part>6.5?enamel.rgb:COLOR.rgb;
	float metal=.19;
	float rough=.482;
	vec3 glow=vec3(.0);
	if(part>4.5 && part<5.5 && axis.z>.82){
		vec2 q=p.xy-vec2(sign(p.x)*2.733,1.245);
		vec2 margin=vec2(1.289,.724)-abs(q);
		vec2 slope=clamp(eye.xy/max(.33,eye.z),vec2(-1.),vec2(1.));
		float variant=fract(dot(MODEL_MATRIX[3].xz,vec2(.091,.442))+sign(p.x)*.271);
		// The rear wall is 0.94 m behind the glass. Product shelves sit
		// 0.11 m back, so nearby merchandise shifts less across the opening.
		vec2 frame=vec2(.5,.458)+q/vec2(4.,3.);
		float mip=max(.0001,px*.276);
		vec3 room=art_color(street_display(stock,variant,frame,slope,mip,TIME));
		vec2 front=vec2(.5,.5)+(q+vec2(.0,.108)-slope*.11)/vec2(2.88,-1.80);
		vec2 st=vec2(front.x*.5+step(.0,p.x)*.5,front.y);
		vec4 plate=textureGrad(products,st,dx/vec2(5.76,-1.8),dy/vec2(5.76,-1.8));
		float reveal=.63+.37*smoothstep(.0,.095,min(margin.x,margin.y));
		float spot=.5+.5*cos(q.x*6.871);
		float shop=night?.465:.719;
		vec3 display=mix(room*shop,plate.rgb*(.867+.142*spot),plate.a);
		display+=vec3(.139,.081,.042)*smoothstep(.409,.709,q.y)*(.7+.3*spot);
		vec3 film=glass_condition(p.xy,margin,wet?1.:.0,length(eye));
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		ray.xz+=vec2(film.x,film.x*.577);
		vec3 street=art_color(coastal_glass(at,ray,!night && gas_sun.w<.67,night,wet));
		if(gas_rt && length(eye)<32.)street=mix(street,trace_city(at+.094*ray,ray,.083),.786);
		float fresnel=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),2.);
		float reflection=clamp((night?.105:.219)+.644*fresnel+film.y*.39,.0,.877);
		vec3 face=pane_finish(mix(display,street,reflection),film,street)*reveal;
		hue=face*.208;
		glow=face*.927*mix(.032,1.,power);
		metal=.063;
		rough=.146+.29*film.y;
		water*=.13;
	}else if(part>3.5 && part<4.5){
		float pattern=.84+.16*detail*cos(p.x*197.);
		glow=hue*power*(night?2.42:.191)*pattern;
		rough=.233;
	}else{
		if(part>.5 && part<1.5){
			metal=.633;
			rough=.349;
		}
		if(detail>.0)hue=metal_finish(hue,plane,.5,metal,detail,rough);
	}
	ALBEDO=hue*(.559+.441*exposure)*(1.-water*.168);
	EMISSION=glow;
	AO=exposure;
	ROUGHNESS=clamp(rough-.174*water,.089,.949);
	METALLIC=metal;
}
