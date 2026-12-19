shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"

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
	ALBEDO = COLOR.rgb*(1.0+rough*0.52);
	ROUGHNESS = 0.64;
	if (COLOR.a < 0.1) {
		EMISSION = COLOR.rgb*(0.19+night*2.38);
		ROUGHNESS = 0.24;
	} else if (COLOR.a < 0.3) {
		// Twenty-four names and taglines, batched on one monochrome atlas.
		vec2 offset = vec2(mod(shop.a,3.0),floor(shop.a/3.0));
		vec2 label = (offset+UV)/vec2(3.0,8.0);
		// A 92 m sector can be culled from its centre. Fade at the
		// storefront itself, before even the closest sector corner is lost.
		float ink = texture(lettering,label,-0.32).r *
			(1.0-smoothstep(104.0,157.0,distance(world,CAMERA_POSITION_WORLD)));
		vec3 letters = art_color(UV.y<0.58 ? vec3(1.0,0.96,0.84) : vec3(1.0,0.78,0.46));
		ALBEDO = mix(shop.rgb,letters,ink)*(0.87+0.11*UV.y+rough*0.39);
		EMISSION = letters*ink*(0.38+night*1.03)+shop.rgb*night*0.41;
		ROUGHNESS = 0.43;
	} else if (COLOR.a < 0.5) {
		float count = mod(shop.a,3.0) == 0.0 ? 7.0 : 10.0;
		float stripe = abs(fract(local.x*count/6.079)-0.5);
		float line = mod(shop.a,5.0) == 0.0 ? 0.44 : 0.25;
		float ivory = smoothstep(line-0.012,line+0.018,stripe);
		vec2 loom = uv*vec2(306.0,290.0);
		float weave = cos(loom.x)*cos(loom.y)*(1.0-smoothstep(1.0,4.3,length(fwidth(loom))));
		ALBEDO = mix(shop.rgb,art_color(vec3(0.91,0.84,0.73)),ivory) * (0.94+0.18*weave+rough*0.29);
		ROUGHNESS = 0.88;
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
	}
}
