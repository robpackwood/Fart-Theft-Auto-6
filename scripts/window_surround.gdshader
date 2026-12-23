shader_type spatial;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D finish_mill_finish : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
#include "res://scripts/palette.gdshaderinc"
uniform sampler2D limestone : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
varying float theme;

void vertex() {
	local = VERTEX;
	theme = INSTANCE_CUSTOM.z;
	UV = VERTEX.xy + vec2(.49,-.47)*VERTEX.z + INSTANCE_CUSTOM.xy*5.;
	COLOR.rgb = art_color(COLOR.rgb);
}

void fragment() {
	vec3 data = texture(limestone,UV).rgb;
	float shadow = 1.-.32*smoothstep(.54,.76,-local.y);
	float grime = smoothstep(.51,.93,data.b)*(.31+.69*smoothstep(.27,.72,-local.y));
	float metal = 1.-smoothstep(.046,.115,COLOR.g);
	vec3 stone = COLOR.rgb * mix(vec3(.94,.953,.92),vec3(.43,.54,.68),theme);
	ALBEDO = mix(stone, COLOR.rgb,metal)*shadow*(.88+.26*data.r-.23*grime-.24*data.g);
	float height = .0018*(data.r-.47*data.g);
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 u = cross(dy,NORMAL), v = cross(NORMAL,dx);
	float det = dot(dx,u);
	NORMAL = normalize(NORMAL-(dFdx(height)*u+dFdy(height)*v)*sign(det)/max(1.e-8,abs(det)));
	ROUGHNESS = mix(.79,.36,metal)+.062*data.g;
	METALLIC = metal*.71;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 trim=texture(finish_mill_finish,UV*2.43).rgb;
	float brushed=trim.r-.5;
	float fade=metal*(1.-smoothstep(.008,.067,max(fwidth(UV.x),fwidth(UV.y))));
	ALBEDO*=1.+fade*(.142*brushed-.24*trim.b*grime);
	ROUGHNESS+=fade*(.191*(trim.g-.51)+.146*trim.b);
#endif
	AO = shadow*(1.-.41*data.g);
}
