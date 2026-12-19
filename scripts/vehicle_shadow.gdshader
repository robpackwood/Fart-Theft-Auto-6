shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform bool night = false;
instance uniform vec2 grade = vec2(0.0);
instance uniform float airborne = 0.0;
varying vec2 ground;
varying vec2 sun;
varying flat float opacity;

void vertex() {
	opacity=1.-smoothstep(48.,88.,distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz));
	vec2 right = normalize(MODEL_MATRIX[0].xz);
	vec2 back = vec2(-right.y, right.x);
	vec2 light = vec2(0.325, 1.0);
	sun = vec2(dot(light,right),dot(light,back));
	ground = VERTEX.xz * vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz)) * 1.95 + sun * 0.8;
	vec2 offset = right*ground.x+back*ground.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + vec3(offset.x,dot(offset,grade),offset.y),1.0);
}

float body(vec2 at, vec2 half_size, float blur) {
	float d = length(max(abs(at)-half_size + 0.27, vec2(0.0)))-0.27;
	return 1.0 - smoothstep(-blur,blur,d);
}

void fragment() {
	float tire = 1.0 - smoothstep(0.068,0.245,length((abs(ground) - vec2(0.85,1.32))*vec2(1.0,0.81)));
	float under = body(ground,vec2(0.966,2.16),0.37+0.23*airborne);
	tire *= 1.0-smoothstep(0.0,0.35,airborne);
	under *= 1.0-0.86*smoothstep(0.0,2.15,airborne);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	ALBEDO = vec3(0.001,0.001,0.005);
	ALPHA = 1.0 - (1.0-0.49*under)*(1.0-0.66*tire);
#else
	float chassis = body(ground-sun*(1.25+airborne*0.42),vec2(0.976,2.23),0.20+airborne*0.22);
	float cabin = body(ground-sun*(2.35+airborne*0.42),vec2(0.807,1.21),0.32+airborne*0.22);
	float cast = max(chassis,cabin) * (night ? 0.07 : 0.46);
	ALBEDO = vec3(0.014,0.012,0.063);
	ALPHA = 1.0-(1.0-cast)*(1.0-0.78*under)*(1.0-0.72*tire);
#endif
	ALPHA*=opacity;
}
