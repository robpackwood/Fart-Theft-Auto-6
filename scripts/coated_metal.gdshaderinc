#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D metal_scale : filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D rolled_steel:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D powder_coat:repeat_enable,filter_linear_mipmap_anisotropic;

// Exposed steel shows through chips. Long scratches catch a higher,
// narrower highlight. Preserve the base colour of undamaged paint.
vec3 metal_finish(vec3 paint_color,vec2 coord,float wear,float metalness,float detail,inout float rough){
	vec3 film=texture(powder_coat,coord*1.16).rgb;
	vec3 polish=texture(rolled_steel,coord*.733).rgb-vec3(.5,.487,.508);
	float loss=film.r*wear*detail;
	float exposed=clamp(metalness+loss,.0,1.);
	float stroke=detail*(.223+.777*exposed);
	paint_color*=1.+stroke*(.31*polish.r+.183*polish.b-.148*polish.g);
	rough+=stroke*(.21*polish.g+.14*polish.r-.056*polish.b);
	float scratch=film.g*detail;
	float oxide=(film.b-.5)*detail;
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 weathered=texture(metal_scale,coord*.962).rgb;
	float flake=detail*wear*(.19+.81*metalness);
	oxide+=flake*((weathered.g-.5)*.83-.36*weathered.b);
	loss=clamp(loss+flake*(weathered.r*.274+.264*weathered.b),.0,1.);
#endif
	vec3 steel=mix(vec3(.113,.055,.026),vec3(.247,.224,.201),film.b);
	paint_color*=1.+.327*oxide-.206*loss;
	paint_color=mix(paint_color,steel,clamp(loss*(.47+.42*metalness),.0,.88));
	paint_color+=vec3(.122,.116,.101)*scratch*(.13+.87*metalness);
	rough+=.14*loss-.21*scratch+.092*oxide;
	return paint_color;
}
