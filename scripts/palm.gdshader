shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"
uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lamina : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D veins : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 wind;
varying vec3 local;
varying float phase;
varying float leaf;
varying float stalk;

void vertex() {
	phase = dot(MODEL_MATRIX[3].xz,vec2(0.32,0.49));
	leaf = step(1.5,UV.x);
	stalk = step(3.5,UV.x);
	UV.x -= (leaf+stalk)*2.0;
	local = VERTEX;
	vec3 draft = vec3(wind.x,0.0,wind.y);
	float gust = sin(TIME*1.83+phase+local.x+local.z);
	float trunk = leaf > 0.5 ? 1.0 : smoothstep(0.0,4.7,local.y);
	// Individual bends keep adjacent trees from sharing the same silhouette.
	VERTEX.xz += vec2(cos(phase*6.83),sin(phase*4.7))*trunk*0.24;
	vec2 breeze = vec2(dot(draft,normalize(MODEL_MATRIX[0].xyz)),dot(draft,normalize(MODEL_MATRIX[2].xyz)));
	VERTEX.xz += breeze*(0.085+gust*0.033)*trunk;
	if (leaf > 0.5) {
		vec2 offset = local.xz-vec2(0.19,0.0);
		float extent = length(offset);
		float lean = dot(offset,vec2(sin(phase),cos(phase)));
		float flutter = sin(TIME*5.13+phase+offset.y*10.54+offset.x*4.26);
		VERTEX.y += lean*0.116+extent*(0.035*gust+0.015*flutter*UV.y*(1.0-stalk));
		VERTEX.xz += offset*0.085*cos(phase+lean*0.46);
	}
	COLOR.rgb = art_color(COLOR.rgb);
}

void fragment() {
	if (leaf>0.5) {
		float sun = smoothstep(2.96,6.12,local.y);
		float detail = 1.0-smoothstep(0.11,0.73,fwidth(UV.x));
		float rib = 1.0-smoothstep(0.012,0.055,abs(UV.x-0.5));
		float fiber = sin(57.3*UV.x+UV.y*0.44+phase);
		vec2 fleshy = vec2(mix(0.191,0.313,UV.x),mix(0.305,0.079,UV.y));
		vec3 sample_color = texture(lamina,fleshy).rgb;
		vec3 pigment = COLOR.rgb * mix(vec3(0.63,0.78,0.88),vec3(1.05,1.07,0.90),sun);
		pigment *= 0.82+0.14*UV.y+0.15*sun+detail*(rib*0.27+fiber*0.07);
		pigment *= mix(vec3(0.91),vec3(1.13,1.19,1.07),sample_color.g);
		vec3 dry = art_color(vec3(0.59,0.43,0.19));
		float fringe = smoothstep(0.78,1.0,UV.y+0.069*fiber)*(1.0-sun)*detail;
		pigment = mix(pigment,dry,fringe*0.45);
		vec3 shaft = mix(dry,pigment,0.66)*(0.76+0.37*sin(UV.x*3.14));
		ALBEDO = mix(pigment,shaft,stalk);
		NORMAL_MAP = texture(veins,fleshy).rgb;
		NORMAL_MAP_DEPTH = detail*0.33;
		BACKLIGHT = ALBEDO*0.52;
		AO = 0.57+0.43*smoothstep(0.17,1.85,length(local.xz));
		ROUGHNESS = 0.61+0.14*stalk;
		SPECULAR = 0.16;
	} else {
		vec2 p = UV+vec2(phase*0.44,phase*0.56);
		float root = smoothstep(0.0,0.68,local.y);
		float ring = fract(local.y*5.64+0.058*sin(UV.x*18.85));
		float groove = (1.0-smoothstep(0.0,0.12,ring))*(1.0-smoothstep(0.035,0.12,fwidth(local.y)));
		float shade = smoothstep(3.2,4.76,local.y);
		ALBEDO = texture(bark,p).rgb*vec3(1.04,0.96,0.84)*(0.57+0.44*root-groove*0.24-shade*0.24);
		NORMAL_MAP = texture(relief,p).rgb;
		NORMAL_MAP_DEPTH = 0.92;
		ROUGHNESS = 0.89;
		AO = 0.56+0.43*root-shade*0.17;
	}
}
