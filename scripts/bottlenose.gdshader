shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"

OBJECT_VALUE vec4 coat=vec4(1.,1.,1.,0.);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D pigment : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D surface:filter_linear_mipmap_anisotropic,repeat_enable;
varying flat float finish;

void vertex(){
	finish=UV2.x;
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment(){
	// The healed marks follow the bind-pose UVs through the tail stroke.
	vec2 uv=UV+vec2(.027*coat.a+.046*step(.0,UV2.y),.023*coat.a);
	vec4 skin=texture(surface,uv);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec2 a=dFdx(UV),b=dFdy(UV);
	vec3 u=dx*b.y-dy*a.y;
	vec3 v=dy*a.x-dx*b.x;
	float direction=sign(a.x*b.y-a.y*b.x);
	vec3 grad=(u*(skin.x-.5)+v*(skin.y-.5))*direction*inversesqrt(max(1.e-18,max(dot(u,u),dot(v,v))));
	bool eye=finish>1.5;
	if(!eye)NORMAL=normalize(NORMAL+grad*1.48);
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec3 base=COLOR.rgb*(eye?vec3(1.):coat.rgb*(.81+.395*skin.a));
	ALBEDO=base;
	ROUGHNESS=eye?.102:skin.b;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 mottles=texture(pigment,uv*vec2(2.3,1.52)).rgb;
	if(!eye){
		float focus=1.-smoothstep(4.,27.,length(VERTEX));
		base*=1.+focus*((mottles.r-.5)*.348+.216*mottles.b);
		ALBEDO=base;
		ROUGHNESS=clamp(skin.b+focus*(.097*(mottles.r-.5)+.014*(mottles.g-.5)),.168,.51);
	}
#endif
	SPECULAR=eye?.78:.545;
	EMISSION=.096*base+vec3(.64,.86,.975)*(rim*.17+.057*pow(max(0.,1.-abs(ray.y-.51)),16.));
}
