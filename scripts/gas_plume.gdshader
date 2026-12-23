shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform sampler2D wisps : repeat_enable,filter_linear_mipmap;
uniform bool face_viewer = false;
uniform float age = 0.0;
uniform float phase = 0.0;
uniform float strength = 1.0;
uniform vec2 airflow = vec2(0.0);
uniform vec2 light_direction = vec2(-0.2, -0.8);
uniform vec4 light_tint : source_color = vec4(1.0, 0.94, 0.82, 1.0);
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/particle_volume.gdshaderinc"
uniform float daylight = 1.0;

float random_at(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise_at(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(random_at(cell), random_at(cell + vec2(1, 0)), f.x),
		mix(random_at(cell + vec2(0, 1)), random_at(cell + vec2(1, 1)), f.x), f.y);
}

void vertex(){
	// The duck's puff may be viewed from the photo or chase camera
	// after the simulation step finishes. Orient it at draw time.
	if(face_viewer){
		float size=length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX=mat4(vec4(size,.0,.0,.0),vec4(.0,size,.0,.0),
			vec4(.0,.0,size,.0),VIEW_MATRIX*MODEL_MATRIX[3]);
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// A round core expands into individual billows. On each billow the
	// pseudo-normal rolls from a cool underside to a lemon-yellow rim.
	vec2 shape = p - airflow * dot(p,airflow)*0.20;
	float twist = 0.6*age + 0.23*phase;
	vec2 q = mat2(vec2(cos(twist),sin(twist)),vec2(-sin(twist),cos(twist)))*shape;
	vec2 uv = q*2.76 + vec2(phase,-age*1.25) - airflow*age;
	// Two continuous flow layers. The pale fibres peel away faster
	// than the dense rolling front, even when the camera is still.
	vec3 front=texture(wisps,uv*.151+phase*.671).rgb;
	vec2 flow=vec2(front.x-.503,front.z-.501);
	vec3 fine=texture(wisps,q.yx*.817+vec2(age*.36,phase+age*.49)+flow*.165).rgb;
	uv+=flow*.293;
	float lobe = noise_at(uv);
	float fold = noise_at(uv*2.64);
	float swirl = lobe*.409+fold*.171+front.r*.236+fine.r*.113+fine.b*.071;
	float curl=(front.g-.781)*.084+(fine.g-.781)*.048;
	swirl+=curl;
	float edge = length(shape) + (0.52-swirl)*(0.566+age*0.59);
	float mask = 1.0-smoothstep(0.445-age*0.28,0.738+age*0.139,edge);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 volume=volume_at(q*.487+.5+flow*.045,age);
	float plume=volume.r*(.79+.45*volume.g)+.26*volume.b;
	mask=mix(mask,clamp(plume,.0,1.),.53);
	swirl+=.31*(volume.g-.366)+.24*(volume.b-.113);
#endif
	vec2 sun = normalize(light_direction + vec2(-0.26,-0.49));
	vec3 normal = normalize(vec3(shape, sqrt(max(0.01,0.53-edge*edge))));
	float lit = dot(normal, vec3(sun*0.92,0.35))*0.45+0.46;
	lit += (swirl-.5)*.633+curl*.49+.019*(fine.b-.5);
	float rim = smoothstep(0.47,0.62,edge) * (1.0-smoothstep(0.62,0.70,edge));
	vec3 shadow = vec3(0.105,0.40,0.135);
	vec3 mid = vec3(0.54,0.86,0.012);
	vec3 bright = vec3(0.96,1.0,0.31);
	vec3 paint = mix(shadow,mid,smoothstep(0.10,0.63,lit));
	paint = mix(paint,bright,smoothstep(0.60,0.97,lit));
	paint += vec3(0.25,0.30,0.17)*rim*(0.25+lit);
	paint += vec3(0.26,0.27,0.47)*smoothstep(0.82,0.93,lit)*smoothstep(0.43,0.55,edge);
	ALBEDO = art_color(paint) * mix(vec3(1.0),light_tint.rgb,0.21) * (0.57+daylight*0.43);
	float fade_at_quad = 1.0 - smoothstep(0.79, 1.0, max(abs(p.x), abs(p.y)));
	float density=mix(.571,1.,smoothstep(.16,.62,swirl));
	density*=1.-smoothstep(.24,.84,age)*.37;
	ALPHA = min(.858,mask*density*(1.-age)*.814*strength)*fade_at_quad;
}
