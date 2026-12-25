shader_type spatial;
#include "res://scripts/bridge_insert.gdshaderinc"
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/stone_finish.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"

global uniform vec4 gas_sun;
OBJECT_VALUE vec3 route_paint=vec3(.159,.376,.426);
uniform bool storm;
varying vec3 world;
varying vec3 direction;
varying float exposure;
varying flat float finish;
varying flat float power;

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D steel_cable : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D rail_mill : repeat_enable,filter_linear_mipmap_anisotropic;
#endif

void vertex(){
	// UV2.x tags only the scrolls between structural posts. The near
	// geometry stays opaque until the filtered elevation covers the bay.
	if(UV2.x>1.5){
		float pixel=stay_pixel(MODELVIEW_MATRIX,PROJECTION_MATRIX,VIEWPORT_SIZE.y,vec3(UV2.y,1.012,0.));
		if(pixel>=STAY_PITCH)VERTEX=vec3(.0);
	}else if(UV2.x>.5 && insert_mix(MODELVIEW_MATRIX,PROJECTION_MATRIX,VIEWPORT_SIZE.y)>=1.){
		VERTEX=vec3(.0);
	}
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	direction=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	exposure=UV.y;
	finish=UV.x;
	power=lamp_supply(MODEL_MATRIX[3].xz);
	if(finish==5. || finish==7.){
		COLOR.rgb=route_paint;
		if(finish==7.)COLOR.rgb=mix(route_paint,vec3(.969,.913,.792),.17);
	}
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment(){
	vec3 n=abs(direction);
	vec2 p=n.y>max(n.x,n.z)?world.xz:vec2(n.x>n.z?world.z:world.x,world.y);
	vec2 dx=dFdx(p),dy=dFdy(p);
	float size=max(length(dFdx(world)),length(dFdy(world)));
	float near=1.-smoothstep(.008,.062,size);
	float detail=1.-smoothstep(.037,.171,size);
	float wet=storm?.47+.53*max(.0,direction.y):.0;
	vec3 paint=COLOR.rgb;
	float metal=.0;
	float rough=.63;
	float bump=.0;
	vec3 light=vec3(.0);
	// Use world coordinates so adjacent panels meet without restarting
	// the tide line or repeating a single scratch at every joint.
	if(finish==2.){
		float algae=1.-smoothstep(-2.62,-1.79,world.y+.104*sin(p.x*12.51));
		float damp=max(wet,.37*algae);
		rough=.792;
		paint=stone_finish(paint,p,dx,dy,vec2(.68,.19),.94,.862,.826,damp,.75,bump,rough);
		paint*=mix(vec3(1.),vec3(.235,.401,.304),algae);
		if(direction.y>.64 && world.y<.18){
			float joint=.5-abs(fract(world.x*1.481481)-.5);
			float seam=1.-smoothstep(.0,.012+.6*size,joint);
			paint*=1.-.32*seam*detail;
			bump-=.002*seam;
		}
	}else if(finish==3.){
		float dark=1.-smoothstep(.021,.48,gas_sun.w);
		float glow=power*dark;
		float rib=.5+.5*cos(78.*p.x);
		paint*=.841+.192*rib*near;
		rough=.227;
		float lamp_strength=world.y<.86?1.161:(world.y<5.3?3.434:3.097);
		light=paint*glow*(lamp_strength+rib*near*.345);
	}else{
		bool raw=finish==1.||finish==4.;
		rough=raw?.329:.458;
		metal=raw?.718:.251;
		if(detail>.0){
			vec2 scale=vec2(.764,.24);
			vec3 flow=textureGrad(runoff_map,p*scale,dx*scale,dy*scale).rgb;
			float rust=detail*(.17+.713*flow.r*flow.g+.258*(1.-smoothstep(.0,.82,world.y)));
			paint=metal_finish(paint,p*1.06,rust,metal,detail,rough);
			paint=mix(paint,art_color(vec3(.478,.294,.152)),.371*rust*rust);
			paint*=1.-.212*flow.r*detail;
			bump=.00057*flow.b;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
			vec3 mill=textureGrad(rail_mill,p*.836,dx*.836,dy*.836).rgb;
			paint*=1.+near*(.174*(mill.g-.5)-.197*mill.r);
			paint=mix(paint,art_color(vec3(.48,.246,.142)),mill.b*near*rust*.589);
			bump+=.00071*(mill.g-mill.r);
			rough+=near*.184*mill.r;
#endif
			if(finish==4.){
				float strands=sin(187.*world.y+197.*p.x);
				paint*=1.+.184*strands*near;
				bump+=.00068*strands;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
				vec3 cable=textureGrad(steel_cable,p*2.84,dx*2.84,dy*2.84).rgb;
				paint*=1.+near*(.52*(cable.z-.66)+.182*(cable.r-.5));
				bump+=near*.0017*cable.b;
#endif
			}
		}
	}
	ALBEDO=paint*(.51+.49*exposure)*(1.-.213*wet);
	ROUGHNESS=clamp(rough-.182*wet,.123,.951);
	METALLIC=metal;
	AO=exposure;
	EMISSION=light;
	vec3 u=dFdx(VERTEX),v=dFdy(VERTEX);
	vec3 a=cross(v,NORMAL),b=cross(NORMAL,u);
	float det=dot(u,a);
	NORMAL=normalize(NORMAL-near*sign(det)*(a*dFdx(bump)+b*dFdy(bump))/max(.00000001,abs(det)));
}
