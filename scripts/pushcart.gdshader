shader_type spatial;
render_mode cull_disabled;

#include "res://scripts/palette.gdshaderinc"

global uniform vec4 gas_sun;
global uniform vec4 gas_air;
global uniform vec4 gas_front;
global uniform vec3 gas_horizon;
global uniform vec3 gas_sky;
uniform vec3 pigment : source_color = vec3(.705,.23,.18);
uniform sampler2D canvas : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brushed : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 axis;

void vertex(){
	local=VERTEX;
	axis=NORMAL;
	// The hem and the welt follow exactly the same displacement.
	// Hold the upper edge to the rigid tips of the umbrella ribs.
	if(VERTEX.y>2.25 && VERTEX.y<2.51 && (UV.x==7. || UV.x==11.)){
		float phase=dot(MODEL_MATRIX[3].xz,vec2(.88,.38))+dot(VERTEX.xz,vec2(7.1,-4.3));
		float wind=gas_air.z;
		float sway=(.004+wind*.019)*(1.-smoothstep(2.37,2.51,VERTEX.y));
		VERTEX.xz+=sway*vec2(sin(TIME*3.5+phase),cos(TIME*2.7+.72*phase));
	}
}

void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	int role=int(UV.x+.5);
	vec3 facing=abs(axis);
	vec2 point=facing.y>max(facing.x,facing.z)?local.xz:(facing.x>facing.z?local.zy:local.xy);
	vec3 grain=texture(brushed,point*vec2(.92,1.71)).rgb;
	vec3 thread=texture(canvas,point*1.36).rgb;
	float rain=clamp(gas_front.y,.0,1.);
	float night=1.-smoothstep(.01,.47,gas_sun.w);
	float close=1.-smoothstep(4.,17.,length(VERTEX));
	float metal=.0;
	float rough=.55;
	float detail=.0;
	float glow=.0;
	vec3 color=art_color(COLOR.rgb);
	if(role==11){
		if(COLOR.g<.57)color=pigment*1.12;
		color*=.72+.55*thread.g;
		rough=.88-.27*rain;
		detail=.0014*thread.g;
	}else if(role<=6 && role!=4){
		if(role==1){
			// Keep the contact shading baked into the red enamel source.
			color=pigment*pow(max(.0,COLOR.r/.706),1.78);
			rough=.31;
			metal=.24;
		}else{
			rough=role==2?.52:(role==3?.354:.185);
			metal=role==2?.37:.74;
		}
		color*=.91+.22*grain.r-.106*grain.g;
		rough+=.122*grain.b+.087*grain.g-.112*rain;
		detail=.00017*grain.r;
	}else if(role==8 || role==10){
		glow=(role==8?.72:1.23)*(.54+2.19*night);
		rough=.25;
	}else if(role==13){
		rough=.2;
		color=mix(color,pigment,.27);
		glow=.23+.29*night;
	}else if(role==14){
		rough=.421+.26*thread.g;
		color*=.814+.328*thread.g;
		detail=.0012*thread.g;
	}else if(role==4){
		color*=.9+.22*grain.g;
		rough=.82;
	}
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 a=cross(dy,NORMAL),b=cross(NORMAL,dx);
	float det=dot(dx,a);
	vec3 bump=(dFdx(detail)*a+dFdy(detail)*b)*sign(det)/max(abs(det),1.e-9);
	NORMAL=normalize(NORMAL-close*clamp(bump,vec3(-.18),vec3(.18)));
	// Counter and chalkboard light are baked in the cart's local frame.
	// All carts share this response without extra omnidirectional lights.
	float beam=smoothstep(.93,1.16,local.y)*(1.-smoothstep(1.57,1.8,local.y));
	beam*=max(.0,.47+.53*axis.y)*max(.0,1.-abs(local.z-.166));
	beam+=float(local.z>.405 && local.y<1.011 && abs(local.x)<.54)*smoothstep(.4,1.,local.y)*max(.0,axis.z);
	vec3 lamp=night*color*vec3(1.,.73,.45)*beam*(1.18+.94*metal);
	if(role==11 && local.y>2.34){
		float wash=1.-smoothstep(.48,1.49,length(local.xz-vec2(.0,.24)));
		lamp+=night*color*vec3(.317,.196,.096)*wash;
	}
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float gloss=metal*(1.-rough);
	vec3 reflected=mix(gas_horizon,gas_sky,smoothstep(.0,.56,ray.y))*(.21+.46*smoothstep(-.21,.0,ray.y));
	float strip=exp(-abs(ray.y-.04)*15.);
	reflected+=vec3(1.,.82,.58)*strip*(.57-.24*night);
	ALBEDO=color;
	METALLIC=metal;
	ROUGHNESS=clamp(rough,.139,.935);
	EMISSION=lamp+color*(glow+.029+.118*night)+reflected*gloss*.58*mix(vec3(.54),color,.63);
}
