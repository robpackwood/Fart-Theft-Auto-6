shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"

uniform sampler2D aggregate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool night;
uniform bool wet;
varying vec3 world;
varying vec3 outward;
varying flat float joinery;
varying flat float lot;

void vertex() {
	// Separate brass from painted timber and stone before the vertex
	// colour conversion. Only brass has this much red over blue.
	joinery = COLOR.r-COLOR.b > 0.31 ? 1.0 : (COLOR.r>0.77 ? 0.0 : 0.5);
	lot = mineral_hash(floor(MODEL_MATRIX[3].xz+0.5));
	COLOR.rgb = art_color(COLOR.rgb);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	outward = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	// Alpha tags the finish. Brass and stone share a roughness map,
	// patterned slates and dormer glazing only cover the pitched roofs.
	vec2 p = abs(outward.y) > 0.8 ? world.xz : vec2(abs(outward.x) > 0.5 ? world.z : world.x, -world.y);
	float grit = aggregate_relief(aggregate, p * 0.82);
	float dust = mineral_field(p * vec2(11.4, 1.68));
	float grime = smoothstep(0.49, 0.82, dust) * 0.16;
	vec3 finish = COLOR.rgb * (1.01 + 1.18 * grit - grime);
	float shade = smoothstep(0.1, 1.2, world.y) * 0.24 + 0.76;
	// Use metric dimensions from each face. Four millimetres of polished
	// brass around a handle reads differently from a chipped board edge.
	vec2 meters = UV*UV2;
	vec2 border = min(UV,vec2(1.0)-UV)*UV2;
	float margin = min(border.x,border.y);
	float pixel = max(0.00025,max(length(dFdx(meters)),length(dFdy(meters))));
	float close_up = 1.0-smoothstep(0.009,0.052,pixel);
	float edge_wear = (1.0-smoothstep(0.0015,0.006+pixel,margin))*close_up;
	float bevel = (1.0-smoothstep(0.0001,0.0038+pixel,margin))*close_up;
	float profile = -bevel*0.0021;
	// Grain follows the length of each painted rail and stile.
	vec2 board = UV2.x>UV2.y ? meters : meters.yx;
	float grain = 0.0;
	if (close_up>0.0) {
		grain = (mineral_field(board*vec2(5.8,142.0)+vec2(8.0*lot,dust*0.91))-0.5)*close_up;
	}
	ALBEDO = finish * shade * (wet ? 0.82 : 1.0);
	ROUGHNESS = (wet ? 0.32 : 0.68) + grit * 0.29;
	if (COLOR.a < 0.1) {
		EMISSION = COLOR.rgb * (night ? 2.1 : 0.31);
	} else if (COLOR.a < 0.35) {
		vec2 tile = p * vec2(3.71, 5.89);
		tile.x += mod(floor(tile.y), 2.0) * 0.5;
		vec2 edge = abs(fract(tile) - 0.5);
		vec2 aa = clamp(fwidth(tile), vec2(0.017), vec2(0.35));
		vec2 gap = smoothstep(vec2(0.486) - aa, vec2(0.49), edge);
		float stone = mineral_hash(floor(tile));
		float row = mix(0.68, 1.13, smoothstep(0.0, 0.49, fract(tile.y)));
		float detail = 1.0 - smoothstep(0.17, 0.65, max(aa.x, aa.y));
		ALBEDO *= mix(0.91, (0.84 + stone * 0.31) * row * (1.0 - max(gap.x, gap.y) * 0.52), detail);
		profile += (fract(tile.y)*0.007-max(gap.x,gap.y)*0.0021)*detail;
		ROUGHNESS = wet ? 0.24 : 0.59;
	} else if (COLOR.a < 0.6) {
		float warm = step(0.57, mineral_hash(floor(p * 0.75)));
		EMISSION = night ? art_color(vec3(1.0, 0.68, 0.33)) * warm * 0.62 : finish * 0.36;
		ROUGHNESS = 0.19;
		METALLIC = 0.36;
	} else if (joinery > 0.8) {
		float oxide = smoothstep(0.61,0.88,dust+grit*0.73+(1.0-shade)*0.41)*(1.0-edge_wear);
		ALBEDO = mix(ALBEDO,art_color(vec3(0.19,0.38,0.32)),oxide*0.79);
		ALBEDO = mix(ALBEDO,art_color(vec3(0.98,0.78,0.46)),edge_wear*0.51);
		METALLIC = 0.77-oxide*0.53;
		ROUGHNESS = clamp(0.31+oxide*0.41+grain*0.22+grit*0.16-edge_wear*0.14,0.15,0.86);
		profile += grain*0.00012;
	} else if (joinery > 0.3) {
		vec3 enamel = mix(vec3(0.70,0.89,0.89),vec3(1.26,1.04,0.84),lot);
		float wear = smoothstep(0.77,0.99,dust+grit*1.31+(1.0-shade)*0.31+grain*0.19+edge_wear*0.22);
		vec3 wood = art_color(vec3(0.54,0.34,0.19))*(1.0+grain*0.74);
		ALBEDO = mix(ALBEDO*enamel*(1.0+grain*0.18),wood,wear*0.68);
		ROUGHNESS = (wet?0.21:0.42)+wear*0.31-grain*0.12;
		profile += grain*0.00039-wear*0.00055;
	} else {
		float vein = mineral_field(p*vec2(1.81,23.2)+dust*0.56);
		float chip = smoothstep(0.46,0.81,edge_wear*0.52-vein*0.32+grit*1.14);
		ALBEDO *= 0.87+vein*0.26-chip*0.26;
		profile += (grit*0.0026-chip*0.0029)*close_up;
	}
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 a = cross(dy,NORMAL), b = cross(NORMAL,dx);
	float det = dot(a,dx);
	vec3 change = (a*dFdx(profile)+b*dFdy(profile))*sign(det)/max(abs(det),0.0000001);
	NORMAL = normalize(NORMAL - change);
}
