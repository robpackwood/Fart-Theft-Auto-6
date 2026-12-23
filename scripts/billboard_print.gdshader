shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"

uniform vec4 ink:source_color;
uniform vec4 accent:source_color;
uniform sampler2D studio:source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform int treatment;
uniform bool night;
uniform bool wet;
varying vec3 p;
varying vec3 axis;
varying float exposure;
varying flat float part;
varying flat float circuit;

void vertex(){
	p=VERTEX;
	axis=NORMAL;
	exposure=UV.y;
	part=UV.x;
	circuit=night?lamp_supply(MODEL_MATRIX[3].xz):.0;
	COLOR.rgb=art_color(COLOR.rgb);
}

float inside(float dist,float px){
	return 1.-smoothstep(-px,px,dist);
}

vec3 poster(vec2 uv,vec2 dx,vec2 dy,float px){
	vec2 q=uv+vec2(.793,.0);
	float r=length(q);
	float vignette=1.-smoothstep(.12,1.12,length(uv-vec2(.21,.146)));
	vec3 base=ink.rgb*(.438+.296*vignette+.099*uv.y);
	// The larger forms need to read from the opposite side of a junction.
	// Three ink separations with different bleeds and a fine screen.
	float reveal;
	float stripe;
	if(treatment==0){
		reveal=r-.391;
		stripe=r-.345;
	}else if(treatment==1){
		reveal=q.x-.306-.216*q.y;
		stripe=reveal+.062;
	}else{
		reveal=length(q-vec2(-.371,-.337))-.752;
		stripe=reveal+.052;
	}
	vec3 field=mix(ink.rgb,accent.rgb,.13+.62*smoothstep(-.39,.34,q.y-q.x*.346));
	base=mix(base,field,inside(reveal,px));
	base=mix(base,accent.rgb,inside(abs(reveal+.012)-.009,px)*.94);
	base=mix(base,accent.rgb,inside(abs(stripe)-.0036,px)*.84);
	float dots=cos(uv.y*449.+uv.x*249.)*cos(uv.x*449.-uv.y*249.);
	base*=1.-.136*smoothstep(.22,.7,dots)*(1.-smoothstep(.001,.006,px));
	// Reserve a clean strip for the live slogan and two rules around it.
	float rule=inside(abs(uv.y+.026)-.003,px)*inside(abs(uv.x-.342)-.721,px);
	base=mix(base,accent.rgb,rule*.93);
	float rim=inside(abs(abs(uv.y)-.32)-.003,px)*inside(abs(uv.x-.342)-.721,px);
	base=mix(base,accent.rgb,rim*.63);
	if(uv.x<-.366){
		vec2 box=vec2(.5)+vec2(q.x,-q.y)*1.425;
		vec4 product=textureGrad(studio,box,dx*1.425,dy*1.425);
		float shadow=textureGrad(studio,box-vec2(.032,.037),dx*1.767,dy*1.767).a;
		base*=1.-shadow*.495;
		base=mix(base,product.rgb*1.079,product.a);
	}
	return base;
}

void fragment(){
	vec3 n=abs(axis);
	vec2 plane=n.y>max(n.x,n.z)?p.xz:vec2(n.x>n.z?p.z:p.x,p.y);
	vec2 dx=dFdx(plane),dy=dFdy(plane);
	float px=max(length(dx),length(dy));
	float detail=1.-smoothstep(.007,.04,px);
	float rain=wet?.41+.59*max(.0,axis.y):.0;
	vec3 hue=COLOR.rgb;
	vec3 light=vec3(.0);
	float gloss=.452;
	float metal=.0;
	if(part>2.5 && part<3.5){
		vec2 uv=p.xy-vec2(.0,1.88);
		hue=poster(uv,dx,dy,max(.00025,px*.633));
		float edge=max(abs(uv.x)/1.143,abs(uv.y)/.363);
		float lap=inside(abs(uv.x-.491+uv.y*.016)-.002,px);
		float streak=smoothstep(.44,.968,sin(uv.x*51.+sin(uv.x*18.)))
			*smoothstep(-.32,.24,uv.y+sin(uv.x*12.)*.167);
		float film=textureGrad(powder_coat,uv*.86,dx*.86,dy*.86).b;
		float wear=clamp(smoothstep(.932,1.,edge)*.59+film*.053,.0,1.);
		hue=mix(hue,vec3(.396,.327,.217),wear*film*detail);
		hue*=1.-detail*(lap*.148+streak*.091*rain);
		float pool=abs(abs(uv.x)-.72);
		float beam=1.-smoothstep(.0,.894,length(vec2(pool,(.42-uv.y)*.855)));
		light=hue*(.586+.784*beam)*vec3(1.,.905,.769)*circuit;
		gloss=.668+.159*film;
		rain*=1.+.82*streak;
	}else if(part>1.5 && part<2.5){
		float lens=cos(p.x*383.)*cos(p.z*386.);
		hue*=.64+.147*detail*lens;
		light=hue*circuit*(3.46+detail*lens);
		gloss=.243;
	}else{
		metal=part>.5?.714:.28;
		gloss=part>.5?.359:.473;
		float wear=.49+.66*(1.-smoothstep(.237,.746,p.y));
		if(detail>.0)hue=metal_finish(hue,plane,wear,metal,detail,gloss);
		if(part>3.5)hue*=1.-.746*detail*smoothstep(.21,.92,cos(plane.y*366.));
	}
	ALBEDO=hue*(.63+.37*exposure)*(1.-.211*rain);
	EMISSION=light;
	ROUGHNESS=clamp(gloss-.249*rain,.087,.949);
	METALLIC=metal;
	AO=exposure;
}
