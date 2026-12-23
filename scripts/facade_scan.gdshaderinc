// One color and tangent-space detail pair is live on each building.
// The five surface types share a single tower batch, including the roofs.
#include "res://scripts/surface_relief.gdshaderinc"
uniform sampler2D brick_photo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D clay_photo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tile_photo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cement_photo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D render_photo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_detail : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
// The GL driver allocates texture units even for declarations whose lookups
// were optimized away. Keep the array below in range on 16-unit devices.
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D clay_detail : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tile_detail : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cement_detail : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D render_detail : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
#endif
uniform sampler2DArray facade_relief : repeat_enable, filter_linear_mipmap_anisotropic;

// Layers in docs/pack-terrain.gd. Center the response on each source scan
// so the parallax and shadow correction go to zero with the mip transition.
vec2 facade_offset(int finish, vec2 uv, vec2 dx, vec2 dy, vec2 projected, out vec3 response) {
	response = vec3(0.0);
	float fade = relief_weight(dx,dy);
	if (finish > 2 || fade < 0.001) {return uv;}
	vec3 midpoint = finish == 0 ? vec3(.896,.820,.718) :
		(finish == 1 ? vec3(.898,.911,.644) : vec3(.802,.508,.654));
	vec3 gain = finish == 0 ? vec3(1.81,.98,1.75) :
		(finish == 1 ? vec3(1.52,2.8,1.18) : vec3(1.26,3.5,1.12));
	projected *= finish == 0 ? .013 : (finish == 1 ? .010 : .005);
	float layer = float(finish);
	vec3 first = textureGrad(facade_relief,vec3(uv,layer),dx,dy).rgb;
	vec2 q = uv + projected*relief_response(first,midpoint,gain,fade).z;
	vec3 refined = textureGrad(facade_relief,vec3(q,layer),dx,dy).rgb;
	response = relief_response(mix(first,refined,.59),midpoint,gain,fade);
	return uv + projected*response.z;
}

vec3 pigment(sampler2D photo, sampler2D relief, vec2 q, vec2 dx, vec2 dy, out vec2 bump) {
	// Base the color cast on the final mip of this actual texture, not on
	// the red channel. This retains discolored clay and pale mortar.
	vec3 neutral = max(textureLod(photo, vec2(.5), 16.).rgb,vec3(.015));
	vec3 amount = textureGrad(photo,q,dx,dy).rgb / neutral;
	bump = textureGrad(relief,q,dx,dy).rg*2.0-1.0;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	amount = pow(max(amount,vec3(.001)),vec3(.785));
#endif
	return clamp(amount,vec3(.31),vec3(1.91));
}

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
// Derive clay, tile, render and cement relief from their registered
// photographs. Retain the scanned brick normal on the oldest blocks.
vec3 relief_from_photo(sampler2D photo,vec2 p,vec2 dx,vec2 dy,out vec2 bump){
	vec3 neutral=max(textureLod(photo,vec2(.5),16.).rgb,vec3(.015));
	vec3 albedo=textureGrad(photo,p,dx,dy).rgb;
	vec2 spacing=1./vec2(textureSize(photo,0));
	vec2 tap=vec2(textureGrad(photo,p+vec2(spacing.x,.0),dx,dy).g,
				  textureGrad(photo,p+vec2(.0,spacing.y),dx,dy).g);
	bump=clamp((albedo.g-tap)*2.2,vec2(-.43),vec2(.43));
	return clamp(albedo/neutral,vec3(.31),vec3(1.91));
}
#endif

vec3 facade_material(int finish, vec2 coord, vec2 dx, vec2 dy, vec2 projected,
		out vec3 response, out vec2 bump) {
	float span = finish == 0 ? 1.50 : (finish == 1 ? 2.25 : (finish == 2 ? 3.8 : (finish == 3 ? 1.59 : 1.8)));
	dx /= span;
	dy /= span;
	vec2 q = facade_offset(finish,coord/span,dx,dy,projected,response);
	if (finish == 0) {return pigment(brick_photo,brick_detail,q,dx,dy,bump);}
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	if(finish==1)return relief_from_photo(clay_photo,q,dx,dy,bump);
	if(finish==2)return relief_from_photo(tile_photo,q,dx,dy,bump);
	if(finish==3)return relief_from_photo(cement_photo,q,dx,dy,bump);
	return relief_from_photo(render_photo,q,dx,dy,bump);
#else
	if (finish == 1) {return pigment(clay_photo,clay_detail,q,dx,dy,bump);}
	if (finish == 2) {return pigment(tile_photo,tile_detail,q,dx,dy,bump);}
	if (finish == 3) {return pigment(cement_photo,cement_detail,q,dx,dy,bump);}
	return pigment(render_photo,render_detail,q,dx,dy,bump);
#endif
}
