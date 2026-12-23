shader_type spatial;
#include "res://scripts/coated_metal.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"

uniform vec4 tint : source_color;
uniform sampler2D grain_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool luminous = false;
uniform bool pigment_per_instance = false;
varying flat vec4 finish_color;
uniform float metallic_amount = 0.0;
varying vec3 location;
varying vec3 surface_normal;
varying vec3 extent;
varying vec3 local_at;
#include "res://scripts/surface_grain.gdshaderinc"

void vertex() {
	location = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	surface_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	extent=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local_at=VERTEX;
	// BoxMesh has no vertex paint. Compatibility can supply black COLOR
	// when a MultiMesh has only a custom buffer. These pieces carry
	// their complete tint in INSTANCE_CUSTOM.
	if (pigment_per_instance) {
		COLOR = vec4(1.0);
	}
	finish_color = pigment_per_instance
		? vec4(art_color(INSTANCE_CUSTOM.rgb), INSTANCE_CUSTOM.a)
		: vec4(tint.rgb, metallic_amount + (luminous ? 1.0 : 0.0));
}

void fragment() {
	vec2 coords = abs(surface_normal.y) > 0.5 ? location.xz : vec2(location.y, abs(surface_normal.x) > 0.5 ? location.z : location.x);
	float grain = aggregate_relief(grain_map,coords*0.43);
	float weather = mineral_field(coords*vec2(1.13,3.8));
	vec3 sides = (vec3(0.5)-abs(local_at))*extent;
	float edge = max(min(sides.x,sides.y),min(max(sides.x,sides.y),sides.z));
	float falloff=smoothstep(0.0,0.014,edge);
	bool glowing = finish_color.a > 0.75;
	float metallic = finish_color.a - (glowing ? 1.0 : 0.0);
	float metal=metallic*2.95;
	float chamfer=(1.0-falloff)*(1.0-smoothstep(0.008,0.031,fwidth(edge)));
	float shadow=1.0-smoothstep(0.04,0.39,location.y);
	float detail=(glowing ? 0.24:1.0);
	vec3 shade=finish_color.rgb * art_color(COLOR.rgb)*(1.0+detail*(0.63*grain+0.12*(weather-0.5)-0.28*shadow));
	ALBEDO = shade+vec3(0.09,0.092,0.116)*chamfer*(1.0+metal)*detail;
	ROUGHNESS = clamp(mix(0.79,0.34,metal)+grain*0.34+weather*0.08,0.18,0.97);
	if(!glowing){
		float adjustment=.0;
		float distance_fade=1.-smoothstep(.013,.068,length(fwidth(coords)));
		ALBEDO=metal_finish(ALBEDO,coords.yx,.38+.46*shadow+.28*chamfer,metal,distance_fade,adjustment);
		ROUGHNESS=clamp(ROUGHNESS+adjustment,.178,.95);
	}
	METALLIC = metallic;
	EMISSION = glowing ? finish_color.rgb * 0.65 : vec3(0.0);
}
#include "res://scripts/cartoon_light.gdshaderinc"
