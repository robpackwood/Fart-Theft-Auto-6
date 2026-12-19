shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/surface_grain.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
uniform bool garden;
uniform bool night;
uniform bool rain;
uniform bool sunset;
uniform sampler2D stucco : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 outward;
varying float lift;
#include "res://scripts/coastal_reflection.gdshaderinc"

void vertex() {
	COLOR.rgb = art_color(COLOR.rgb);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	outward = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	lift = VERTEX.y;
	if (garden) {
		VERTEX.x += sin(TIME * 2.8 + world.z + world.x) * VERTEX.y * VERTEX.y * 0.093;
	}
}
void fragment() {
	float emissive = 1.0 - step(0.1, COLOR.a);
	float base = smoothstep(0.18, garden ? 0.83 : 3.6, world.y);
	vec3 paint = COLOR.rgb * mix(vec3(0.66, 0.70, 0.85), vec3(1.0), base);
	ALBEDO = paint * (rain ? 0.84 : 1.0);
	EMISSION = COLOR.rgb * (emissive * (night ? 1.18 : 0.24) + (garden ? 0.05 : 0.0));
	ROUGHNESS = rain ? 0.31 : 0.76;
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-normalize(VIEW), normalize(NORMAL));
	float fresnel = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 3.0);
	if (garden || (COLOR.a > 0.71 && COLOR.a < 0.89)) {
		ALBEDO *= mix(vec3(0.36, 0.52, 0.68), vec3(1.04, 1.06, 0.98), smoothstep(0.0, 0.52, lift));
		EMISSION += COLOR.rgb * (night ? 0.03 : 0.13) * (1.0 + fresnel * 0.96);
		ROUGHNESS = rain ? 0.19 : 0.52;
		if(garden && UV.x<1.1){
			float detail=1.0-smoothstep(0.07,0.46,fwidth(UV.x));
			float vein=1.0-smoothstep(0.0,0.12,UV.x);
			float veins=cos(UV.x*40.0+UV.y*3.54);
			ALBEDO*=0.88+UV.y*0.17+detail*(0.32*vein+veins*0.071);
			EMISSION+=COLOR.rgb*fresnel*0.067;
		}
	} else if (COLOR.a > 0.45 && COLOR.a < 0.56) {
		vec3 panorama = coastal_glass(world, ray, sunset, night, rain);
		float floor_y = fract((world.y - 0.32) / 1.55);
		float shade = smoothstep(0.6, 0.99, floor_y);
		float bay = floor((world.x + world.z) * 0.81) + floor(world.y * 0.60) * 37.0;
		float seed = fract(sin(bay * 198.7) * 1928.73);
		vec3 room = vec3(0.04, 0.15, 0.24) * (1.15 - shade * 0.72);
		float lamps = smoothstep(0.31, 0.63, seed) * (1.0 - 0.71 * shade);
		if (night) { room += mix(vec3(1.0, 0.57, 0.23), vec3(0.16, 0.65, 0.82), step(0.84,seed)) * lamps; }
		vec3 pane = art_color(mix(room, panorama, 0.52 + fresnel * 0.36));
		float diagonal = fract((world.x - world.z - world.y * 1.1 + 1.46 * ray.y) * 0.32);
		float shine = smoothstep(0.21, 0.23, diagonal) - smoothstep(0.31, 0.33, diagonal);
		shine += smoothstep(0.35, 0.36, diagonal) - smoothstep(0.38, 0.39, diagonal);
		pane += (night ? vec3(0.025, 0.03, 0.073) : vec3(0.093, 0.134, 0.136)) * shine;
		float blinds=step(0.58,seed)*smoothstep(0.62,0.65,floor_y+0.19*seed);
		float slats=(1.0-smoothstep(0.035,0.10,fwidth(floor_y)))*sin(floor_y*82.0);
		pane *= 1.0-blinds*(0.156+slats*0.093);
		pane += lamps * vec3(0.145, 0.10, 0.053) * smoothstep(0.37, 0.51, floor_y);
		ALBEDO = pane * 0.36;
		EMISSION = pane * 0.90;
		ROUGHNESS = 0.17;
		METALLIC = 0.46;
	} else if (COLOR.a > 0.56 && COLOR.a < 0.70) {
		EMISSION = (0.11 + fresnel * 0.25) * COLOR.rgb;
		ALBEDO *= 1.04 + 0.15 * sin(ray.y * 19.0);
		METALLIC = 0.46;
		ROUGHNESS = 0.19;
	} else if (emissive < 0.5) {
		vec2 coords = vec2(world.x - world.z, world.y - abs(outward.y) * world.z);
		float stone = aggregate_relief(stucco,coords*0.27);
		float wash=mineral_field(coords*vec2(3.78,0.88));
		ALBEDO *= (0.92+stone*1.24+wash*0.12) * (0.83 + 0.17 * smoothstep(-0.70, 0.45, outward.y));
		EMISSION = vec3(0.068, 0.042, 0.045) * (night ? 0.28 : 1.0) * COLOR.rgb;
	}
}
#include "res://scripts/cartoon_light.gdshaderinc"
