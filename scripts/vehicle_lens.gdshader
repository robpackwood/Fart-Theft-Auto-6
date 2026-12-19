shader_type spatial;
#include "res://scripts/bodywork.gdshaderinc"
uniform bool imported_tail = false;
uniform bool lit = false;
uniform bool braking = false;
uniform bool reversing = false;
uniform float signal_side = 0.0;
uniform sampler2D lens_texture : source_color, filter_linear_mipmap_anisotropic;
varying vec3 at;

void vertex() {
	at = VERTEX;
	VERTEX = crush(VERTEX,true);
}

void fragment() {
	float x = abs(at.z);
	float y = at.y;
	float blur = clamp(fwidth(y),0.002,0.027);
	float width = clamp(fwidth(x),0.002,0.03);
	float ridges = 0.5 + 0.5 * cos(x * 219.0) * (1.0-smoothstep(0.004,0.025,width));
	// Small individual light guides at close range blend into the same
	// signature at driving distance. Their glints follow the reflector.
	float resolved = 1.0-smoothstep(0.003,0.017,max(blur,width));
	vec2 cell = abs(fract(vec2(x*38.0,y*50.0))-0.5);
	float led_cell = mix(0.85,1.0-smoothstep(0.29,0.53,max(cell.x,cell.y)),resolved);
	vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float prism = smoothstep(0.17,0.79,ray.y)*(0.27+0.73*ridges);
	float angle = 1.0 - abs(dot(normalize(NORMAL),VIEW));
	vec3 base = texture(lens_texture,UV).rgb;
	bool flashing = signal_side * at.z < 0.0;
	ROUGHNESS = 0.16;
	METALLIC = 0.24;
	if (imported_tail) {
		float rake = max(x - 0.633,0.0);
		float led = 1.0-smoothstep(0.010,0.015 + blur,abs(y-0.903+0.24*rake));
		float strip = 1.0-smoothstep(0.007,0.012 + blur,abs(y-0.790));
		float join = 1.0-smoothstep(0.008,0.014 + width,abs(x-0.758+0.53*(y-0.78)));
		float signature = max(max(led,strip*0.79),join);
		signature *= 0.61+0.45*led_cell;
		if (y > 1.0) {
			signature = braking ? 1.0 : 0.0;
		}
		ALBEDO = base * vec3(0.52,0.18,0.24) * (0.56+0.27*ridges+0.19*led_cell);
		EMISSION = vec3(1.0,0.011,0.035) * ((0.09+0.065*ridges)*(braking ? 4.8 : 1.0) + signature * (lit ? 1.25 : 0.93));
		EMISSION += vec3(1.0,0.28,0.10) * signature * (braking ? 1.48 : 0.42);
		if (flashing && x > 0.64) {
			EMISSION = vec3(1.65,0.57,0.07);
		}
	} else if (at.x > 0.0) {
		ALBEDO = vec3(0.32,0.39,0.43) * (0.55+0.45*ridges);
		EMISSION = reversing ? vec3(1.65,1.87,2.0) : vec3(0.0);
	} else {
		float drl = 1.0-smoothstep(0.008,0.017 + blur,abs(y-0.836+0.043*(x-0.5)));
		float lens_radius = length(vec2(min(abs(x-0.532),abs(x-0.655)),y-0.758));
		float halo = 1.0-smoothstep(0.004,0.008+blur,abs(lens_radius-0.037));
		float bulb = 1.0-smoothstep(0.01,0.036+blur,lens_radius);
		float emitter = max(drl,0.83*halo+bulb*(0.58+0.52*led_cell));
		if (y < 0.57) {
			emitter = lit ? 1.0 : 0.19;
		}
		ALBEDO = base * vec3(0.031,0.076,0.108) * (0.72+0.28*ridges);
		EMISSION = vec3(0.71,0.96,1.0) * emitter * (lit ? 2.4 : 1.08);
		if (flashing && x > 0.66) {
			EMISSION = vec3(1.65,0.57,0.07);
		}
	}
	EMISSION += vec3(0.25,0.31,0.47) * angle * angle + vec3(0.21,0.27,0.38)*prism;
	if (crush_a.w > 0.0) {
		vec3 p = chassis_point(at,true);
		vec4 strike = nearest_hit(p);
		float broken = smoothstep(0.22,0.72,strike.w)*(1.0-smoothstep(0.55,0.95,distance(p,strike.xyz)));
		vec2 shard = (p.xy-vec2(sign(p.x)*0.64,imported_tail ? 0.79 : 0.73))*1.94;
		float line = splinters(shard,strike.w,length(fwidth(shard)))*broken;
		float refraction = fract(sin(dot(floor(shard*vec2(16.0,18.0)),vec2(31.27,59.66)))*22748.0);
		line = max(line,broken*smoothstep(0.86,1.0,refraction));
		EMISSION = EMISSION*(1.0-broken)+vec3(0.29,0.34,0.36)*line;
		ALBEDO = ALBEDO*(1.0-0.59*broken)+vec3(0.35,0.39,0.42)*line;
		ROUGHNESS += 0.36*broken;
	}
}
