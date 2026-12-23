shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D lathe : filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D finish_map : repeat_enable,filter_linear_mipmap;
uniform bool night = false;
uniform bool wet = false;
OBJECT_VALUE float steel_age = 0.0;
varying vec3 pos;
void vertex() {
	pos = VERTEX;
}
void fragment() {
	float r = length(pos.yz);
	float grain = sin(1900.*r)*(1.-smoothstep(.001,.005,fwidth(r)));
	float polish = smoothstep(.23,.74,COLOR.g);
	float lip = smoothstep(.195,.207,r);
	float face = smoothstep(.055,.106,abs(pos.x));
	float residue = texture(finish_map,pos.yz*2.42+vec2(pos.x,.0)).r;
	float dust = smoothstep(.22,.78,residue)*(1.-.71*lip)*(1.-.56*face);
	float rust = smoothstep(.40,.71,residue)*steel_age;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// A lathe cuts across the wheel radius. Take the derivative around
	// the circle analytically so the split at pi never blurs or flashes.
	vec2 arc=vec2(-pos.z,pos.y)*4./(TAU*max(.00054,r*r));
	vec2 at=vec2(atan(pos.z,pos.y+.000001)*4./TAU,r*10.7);
	vec3 cut=textureGrad(lathe,at,vec2(dot(arc,dFdx(pos.yz)),dFdx(r)*10.7),
		vec2(dot(arc,dFdy(pos.yz)),dFdy(r)*10.7)).rgb;
	float close_up=1.-smoothstep(.0014,.009,max(length(dFdx(pos)),length(dFdy(pos))));
	grain=mix(grain,grain*.33+2.27*(cut.r-.498),close_up);
	dust=clamp(dust+close_up*(.44*cut.g+.29*(cut.b-.506))*(1.-lip),.0,1.);
#endif
	vec3 n = normalize(NORMAL);
	if (!FRONT_FACING) n = -n;
	NORMAL = n;
	vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float highlight = 1.-smoothstep(.02,.21,abs(ray.y-.27));
	float glow = .068+.37*highlight+.32*smoothstep(.05,1.,ray.y);
	vec3 metal = art_color(COLOR.rgb)*(1.+.078*grain);
	ALBEDO = mix(mix(metal,vec3(.072,.057,.047),.33*dust),vec3(.114,.044,.018),rust);
	METALLIC = .74-.21*dust-.34*rust;
	ROUGHNESS = .35-.16*polish+grain*.027+.21*dust+.31*rust-(wet?.061:0.);
	EMISSION = COLOR.rgb*glow*(night?.26:.93)*(.054+.73*polish)*(1.-.70*dust)*(1.-.77*steel_age);
}
