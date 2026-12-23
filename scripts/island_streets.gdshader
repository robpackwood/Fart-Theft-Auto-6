shader_type spatial;
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"

#include "res://scripts/coated_metal.gdshaderinc"
uniform sampler2D canopy : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D lettering : repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;
varying vec3 axis;
varying vec3 local;
varying flat vec4 shop;
varying float along;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	axis = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	along = abs(MODEL_MATRIX[0].x)>abs(MODEL_MATRIX[0].z) ? world.x : world.z;
	local = VERTEX;
	COLOR.rgb = art_color(COLOR.rgb);
	shop = vec4(art_color(INSTANCE_CUSTOM.rgb),round(INSTANCE_CUSTOM.a*23.0));
}

void fragment() {
	float night = 1.0-gas_sun.w;
	vec2 uv = abs(axis.y)>0.6 ? world.xz : vec2(abs(axis.x)>0.5 ? world.z : world.x,-world.y);
	float rough = aggregate_relief(stone,uv*0.92);
	float close=1.-smoothstep(.014,.058,max(length(dFdx(world)),length(dFdy(world))));
	float raised=.0;
	ALBEDO = COLOR.rgb*(1.0+rough*0.52);
	ROUGHNESS = 0.64;
	if (COLOR.a < 0.1) {
		EMISSION = COLOR.rgb*(0.19+night*2.38);
	if(gas_city_power.x>.5){
			float p=lamp_supply(world.xz);
			EMISSION*=p*1.41;
			ALBEDO*=mix(.108,1.,p);
		}
		ROUGHNESS = 0.24;
	} else if (COLOR.a < 0.3) {
		// Twenty-four names and taglines, batched on one monochrome atlas.
		vec2 offset = vec2(mod(shop.a,3.0),floor(shop.a/3.0));
		vec2 label = (offset+UV)/vec2(3.0,8.0);
		// A 92 m sector can be culled from its centre. Fade at the
		// storefront itself, before even the closest sector corner is lost.
		float ink = texture(lettering,label,-0.32).r;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		// Recover the painted edge from the monochrome atlas. Leave small
		// text as area coverage once strokes are less than a pixel wide.
		float legible=1.-smoothstep(.009,.036,length(fwidth(UV)));
		ink=mix(ink,smoothstep(.18,.79,ink),.76*legible);
#endif
		ink*=1.0-smoothstep(104.0,157.0,distance(world,CAMERA_POSITION_WORLD));
		vec3 letters = art_color(UV.y<0.58 ? vec3(1.0,0.96,0.84) : vec3(1.0,0.78,0.46));
		ALBEDO = mix(shop.rgb,letters,ink)*(0.87+0.11*UV.y+rough*0.39);
		EMISSION = letters*ink*(0.38+night*1.03)+shop.rgb*night*0.41;
		if(gas_city_power.x>.5){
			float volts=city_supply(world);
			ALBEDO*=mix(.261,1.,volts);
			EMISSION*=volts*1.38;
		}
		ROUGHNESS = 0.43;
		ALBEDO=metal_finish(ALBEDO,uv,.28,.31,close*.77,ROUGHNESS);
		raised=.0037*ink*close;
	} else if (COLOR.a < 0.5) {
		float count = mod(shop.a,3.0) == 0.0 ? 7.0 : 10.0;
		float stripe = abs(fract(local.x*count/6.079)-0.5);
		float line = mod(shop.a,5.0) == 0.0 ? 0.44 : 0.25;
		float ivory = smoothstep(line-0.012,line+0.018,stripe);
		// The warp continues over the valance. Roll the cloth into a
		// flat-felled seam at every other stripe and bleach the outer lip.
		vec2 cloth=vec2(local.x,local.z-local.y)/.748;
		vec3 dye=texture(canopy,cloth+shop.a*.047).rgb;
		float fold=abs(stripe-line)*6.079/count;
		float pixel=clamp(fwidth(local.x),.0007,.043);
		float joint=1.-smoothstep(.002,.01+pixel,fold);
		float row=1.-smoothstep(.0006,.0022+pixel,abs(fold-.011));
		float stitch=row*(.39+.39*cos(774.*cloth.y)*(1.-smoothstep(.001,.006,pixel)));
		float fade=(.68+.32*cos(1.75*shop.a))*smoothstep(.37,1.43,local.z);
		float warp=dye.r-.5;
		float bow=dye.b-.517;
		float sunburn=clamp((.21+.39*(dye.g-.49))*fade,.0,.38);
		vec3 thread=mix(shop.rgb,art_color(vec3(.957,.879,.749)),ivory);
		thread=mix(thread,thread*.75+vec3(.175,.119,.082),sunburn);
		ALBEDO=thread*(.97+close*(.279*warp+.357*bow-.31*joint+.46*stitch));
		ROUGHNESS = .797+.13*warp;
		raised=close*(.00083*warp+.0056*bow-.0037*joint+.0011*stitch);
	} else if (COLOR.a < 0.7) {
		ALBEDO = shop.rgb*(1.0+rough*0.54);
	} else if (COLOR.a < 0.9) {
		float seam = 1.0-smoothstep(0.009,0.015+fwidth(along),abs(fract(along*0.738)-0.5));
		float fade = 1.0-smoothstep(0.01,0.23,fwidth(along));
		ALBEDO *= (0.95+0.91*rough-seam*0.36*fade)*smoothstep(-0.11,0.08,local.y);
		ROUGHNESS = 0.88;
	} else {
		METALLIC = 0.32;
		ROUGHNESS = 0.42+rough*0.31;
		ALBEDO=metal_finish(ALBEDO,uv,.74,.68,close,ROUGHNESS);
	}
	// Reconstruct the height gradient after instancing and across
	// different awning slopes. Fade relief well before the distant LOD.
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 a=cross(dy,NORMAL),b=cross(NORMAL,dx);
	float det=dot(dx,a);
	vec3 slope=(dFdx(raised)*a+dFdy(raised)*b)*sign(det)/max(abs(det),1.e-9);
	NORMAL=normalize(NORMAL-clamp(slope,vec3(-.37),vec3(.37)));
}
