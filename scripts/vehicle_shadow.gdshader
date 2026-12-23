shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform bool night = false;
OBJECT_VALUE vec2 grade = vec2(0.0);
OBJECT_VALUE float airborne = 0.0;
OBJECT_VALUE vec4 axle_centers = vec4(.85,-1.32,.85,1.32);
OBJECT_VALUE vec2 body_half = vec2(.966,2.16);
OBJECT_VALUE vec2 steering_pair = vec2(0.);
OBJECT_VALUE float tread_run = 0.0;
varying vec2 ground;
varying vec2 sun;
varying flat float opacity;
varying flat vec4 turns;

void vertex() {
	turns=vec4(cos(steering_pair),sin(steering_pair));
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
	vec2 axle=ground.y<0.?axle_centers.xy:axle_centers.zw;
	vec2 patch=ground-vec2(sign(ground.x)*axle.x,axle.y);
	if(ground.y<0.){
		vec2 yaw=ground.x<0.?turns.xz:turns.yw;
		patch=mat2(yaw,vec2(-yaw.y,yaw.x))*patch;
	}
	float contact=length(patch*vec2(1.15,.76));
	float tire=1.-smoothstep(.056,.25,contact);
	if(tread_run>0.){
		// A continuous belt touches the deck between the end axles.
		vec2 edge=abs(vec2(abs(ground.x)-axle.x,ground.y))-vec2(.277,tread_run);
		tire=1.-smoothstep(.0,.215,length(max(vec2(.0),edge)));
	}
	float under=body(ground,body_half,.34+.23*airborne);
	tire *= 1.0-smoothstep(0.0,0.35,airborne);
	under *= 1.0-0.86*smoothstep(0.0,2.15,airborne);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	ALBEDO = vec3(0.001,0.001,0.005);
	float core=body(ground,body_half*vec2(.84,.69),.38);
	ALPHA = 1.0 - (1.0-(.45+.18*core)*under)*(1.0-.84*tire);
#else
	float chassis = body(ground-sun*(1.25+airborne*0.42),body_half,0.20+airborne*0.22);
	float cabin = body(ground-sun*(2.35+airborne*0.42),vec2(0.807,1.21),0.32+airborne*0.22);
	float cast = max(chassis,cabin) * (night ? 0.07 : 0.46);
	ALBEDO = vec3(0.014,0.012,0.063);
	ALPHA = 1.0-(1.0-cast)*(1.0-0.78*under)*(1.0-0.72*tire);
#endif
	ALPHA*=opacity;
}
