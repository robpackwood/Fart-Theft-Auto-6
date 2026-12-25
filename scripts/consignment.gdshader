shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/bodywork.gdshaderinc"

OBJECT_VALUE vec4 panel_state OBJECT_SLOT(6) = vec4(0.);
uniform bool inside=false;
uniform sampler2D canvas_fibres : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pressed : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform vec3 gas_sky;
global uniform vec3 gas_horizon;
varying vec3 local;
varying vec3 axis;

void vertex(){
	local=VERTEX;
	axis=NORMAL;
	VERTEX=crush(VERTEX,false);
}

void fragment(){
	int slot=int(round(UV2.x));
	bool paper=slot==12;
	bool spun=slot==11 || paper;
	bool polished=slot==3;
	vec2 uv=abs(axis.y)>.7?local.xz:vec2(abs(axis.x)>.7?local.z:local.x,-local.y);
	vec3 fibre=texture(canvas_fibres,uv*vec2(2.44,4.91)).rgb;
	vec3 grain=texture(pressed,uv*vec2(1.43,1.76)).rgb;
	float wet=inside?.0:panel_state.w*smoothstep(-.27,.74,axis.y+.49*grain.r);
	float dust=inside?.0:panel_state.z*(.08+.29*grain.b);
	float ink=slot==13?1.:.0;
	float metal=slot==2?.67:polished?.86:slot==1?.18:.0;
	vec3 col=art_color(COLOR.rgb);
	col*=spun?(.711+.513*fibre.b+.123*fibre.r):(.827+.307*grain.r+.035*ink);
	col=mix(col,art_color(vec3(.493,.393,.314)),dust*(1.-wet));
	float spec=polished?.29:spun?.91:slot==1?.44:.68;
	vec3 world=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec3 sky=mix(gas_horizon,gas_sky,smoothstep(.0,.76,world.y));
	float rim=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),3.);
	ALBEDO=col*(1.-wet*(spun?.43:.13));
	ROUGHNESS=mix(spec,.19,wet*(spun?.36:.82));
	METALLIC=metal*(1.-dust);
	EMISSION=sky*(.06+.21*rim)*max(.0,world.y)*(metal+.23*wet)+col*(inside?.131:.027);
	NORMAL=normalize(NORMAL+vec3((spun?fibre.rg:grain.rg)-.5,.0)*(spun?.149:.045));
}
