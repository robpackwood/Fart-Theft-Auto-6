shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/block_light.gdshaderinc"
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D lathe : filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D finish_map : repeat_enable,filter_linear_mipmap;
uniform bool night = false;
uniform bool wet = false;
OBJECT_VALUE float steel_age OBJECT_SLOT(0) = 0.0;
OBJECT_VALUE vec2 tread_state OBJECT_SLOT(2) = vec2(0.);
uniform bool saddle = false;
varying vec3 pos;
varying float arch;
void vertex() {
	pos = VERTEX;
	// The wheel rolls through the arch shadow. The recess under the
	// fender stays above the axle regardless of the spinning mould.
	vec3 offset = mat3(MODEL_MATRIX)*VERTEX;
	arch = smoothstep(.018,.225,offset.y/length(MODEL_MATRIX[1].xyz));
}
void fragment() {
	float r = length(pos.yz);
	float pixel = fwidth(r);
	float grain = sin(1900.*r)*(1.-smoothstep(.001,.005,pixel));
	float x = abs(pos.x);
	float swept = saddle ? .0 : smoothstep(.090,.109,r)*(1.-smoothstep(.159,.171,r))
		*(1.-smoothstep(.0356,.038,x))*smoothstep(.025,.033,x);
	float enamel = saddle ? smoothstep(.068,.31,COLOR.r-COLOR.g) : .0;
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
	// Repeated pad contact cleans the rotor in arcs concentric with
	// the hub. Preserve the dark drill holes, slots and inner bell.
	float rings = sin(r*6161.)*(1.-smoothstep(.0003,.0012,pixel));
	float scoring = grain*.4 + rings*.48 + sin(r*971.+1.8*sin(49.*r))*.49;
	float disk = swept*smoothstep(.17,.36,COLOR.g);
	dust *= 1.-.89*disk;
	float shade = clamp(COLOR.a,.12,1.);
	float shelter = (1.-.39*arch)*mix(.43,1.,shade);
	vec3 n = normalize(NORMAL);
	if (!FRONT_FACING) n = -n;
	NORMAL = n;
	vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float finish = clamp(polish*(1.-.68*disk)*(1.-.76*steel_age),.0,1.);
	float blur = max(length(dFdx(ray)),length(dFdy(ray)));
	vec3 block = reflected_block(ray,blur,mix(.088,.009,finish)*(1.-.34*max(float(wet),tread_state.y)),night?.0:1.);
	vec3 metal = art_color(COLOR.rgb)*(1.+.062*grain);
	metal = mix(metal,art_color(vec3(.496,.498,.51))*(1.+.162*scoring),disk*.87);
	float soil = clamp(dust*.18+.19*(1.-shade),.0,1.);
	ALBEDO = mix(mix(metal,vec3(.054,.043,.034),soil),vec3(.114,.044,.018),rust)*shelter;
	METALLIC = clamp(.76-.18*dust-.34*rust-.46*enamel+.08*disk,.12,.91);
	ROUGHNESS = clamp(.35-.163*finish+grain*.023+.16*dust+.32*rust
		+.043*disk*scoring-.078*max(float(wet),tread_state.y),.122,.95);
	float stain=tread_state.x*(.054+.29*dust+.11*lip)*(1.-disk);
	ALBEDO=mix(ALBEDO,art_color(vec3(.49,.416,.368))*shelter*(1.-.49*tread_state.y),stain);
	ROUGHNESS=mix(ROUGHNESS,.82-.35*tread_state.y,stain);
	METALLIC*=1.-stain;
	AO = shade*(1.-.35*arch);
	AO_LIGHT_AFFECT = .37;
	float glint = pow(1.-clamp(dot(VIEW,n),.0,1.),4.);
	float sky = .032+.22*smoothstep(.01,.78,ray.y);
	float gain = (.19+.68*finish+.35*glint)*(1.-.68*soil);
	EMISSION = (block*gain + vec3(sky*(night?.14:.78))*finish)
		*mix(COLOR.rgb,vec3(1.),.12+glint*.67)*shelter*shade*(1.-.57*steel_age)*(1.-stain);
}
