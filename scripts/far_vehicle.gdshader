shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
render_mode shadows_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/street_rims.gdshaderinc"

global uniform vec4 gas_sun;
global uniform vec3 gas_sky;
global uniform vec3 gas_horizon;
OBJECT_VALUE vec4 lacquer = vec4(.5);
OBJECT_VALUE bool braking = false;
OBJECT_VALUE vec4 lamp_power = vec4(1.);
varying flat float visibility;
varying vec3 world_normal;
varying vec3 body;
void vertex() {
	float d=distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
	visibility=1.-smoothstep(142.,177.,d);
	world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	body=VERTEX;
}
void fragment() {
	// Coverage in an opaque pass keeps the distant fleet out of the
	// transparency queue. No alpha overdraw on the detailed near meshes.
	if (visibility<1.) {
		float d=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		if(visibility<=d) discard;
	}
	float day=gas_sun.w;
	float role=UV.x;
	float paint=1.-step(.5,role);
	float glass=(1.-paint)*(1.-step(1.5,role));
	vec3 enamel=art_color(lacquer.rgb);
	if (lacquer.a>2.5) {
		enamel=mix(enamel,art_color(vec3(.06,.11,.22)),smoothstep(.41,.68,abs(body.z)));
	} else if (lacquer.a>1.5) {
		enamel*=.48+.52*smoothstep(.57,.69,body.y);
	} else if (lacquer.a>.5) {
		enamel*=1.-.58*(1.-smoothstep(.04,.11,abs(abs(body.x)-.18)))*max(0.,world_normal.y);
	}
	vec3 n=normalize(NORMAL);
	// Preserve the rounded door and glass reflections across the transition.
	// At this distance the skyline itself is smaller than the mirror pixels.
	vec3 crown=vec3(body.x*.24,(body.y-.65)*.72,body.z*.077);
	vec3 bend=vec3(body.x*.21,(body.y-1.22)*.52,body.z*.12);
	vec3 coat=normalize(world_normal+mat3(MODEL_MATRIX)*(crown*paint+bend*glass));
	vec3 ray=reflect(mat3(INV_VIEW_MATRIX)*-VIEW,coat);
	vec3 sky=art_color(mix(gas_horizon,gas_sky,smoothstep(.13,.98,ray.y)));
	float road=smoothstep(-.22,.04,ray.y);
	float wall=smoothstep(-.02,.13,ray.y)*(1.-smoothstep(.21,.56,ray.y));
	vec3 gloss=mix(art_color(vec3(.034,.046,.075)),sky,road)*(1.-.53*wall);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	gloss*=.48;
#endif
	float fresnel=pow(1.-clamp(dot(VIEW,n),0.,1.),3.);
	vec3 trim=art_color(COLOR.rgb);
	if(role>4.5) trim=art_color(street_rim(COLOR.rg*2.-1.,UV.y));
	ALBEDO=mix(mix(trim,art_color(vec3(.012,.05,.114)),glass),enamel,paint);
	float shoulder=smoothstep(.02,.54,world_normal.y);
	float belt=smoothstep(.63,.79,body.y)*(1.-smoothstep(.83,.99,body.y));
	float lower=smoothstep(.23,.39,body.y)*(1.-smoothstep(.38,.62,body.y));
	float glint=smoothstep(.04,.18,world_normal.y)*(1.-smoothstep(.32,.72,world_normal.y));
	ALBEDO*=1.-paint*(.54-.49*shoulder-.27*belt-.15*lower);
	float tint=smoothstep(.94,1.42,body.y);
	EMISSION=gloss*(paint*(.174+.39*fresnel+.026*shoulder)+glass*(.22+.32*tint+.29*fresnel));
	EMISSION+=(.26+.74*day)*paint*(enamel*(.14+.17*belt+.065*lower)+glint*art_color(vec3(.34,.38,.45))*(.39+.61*max(0.,coat.x)));
	if(role>2.5 && role<4.5){
		bool tail=role>3.5;
		ALBEDO=tail?art_color(vec3(.63,.05,.04)):art_color(vec3(.67,.77,.84));
		EMISSION=tail?vec3(1.,.036,.009)*(braking?2.45:.12+.87*(1.-day)):vec3(.86,.94,1.)*(.14+1.29*(1.-day));
		vec2 power=tail?lamp_power.zw:lamp_power.xy;
		float delivered=body.x<.0?power.x:power.y;
		if(tail && body.z>.46 && abs(body.x)<.182 && body.y>1.05)delivered=1.;
		EMISSION*=delivered;
		ALBEDO*=.206+.794*delivered;
	}
	ROUGHNESS=.36+.25*step(1.5,role);
	METALLIC=.36*paint+.18*glass;
}
