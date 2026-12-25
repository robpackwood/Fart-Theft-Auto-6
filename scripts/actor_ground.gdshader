shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// The contact patch turns with the
// actor while the longer shadow remains fixed to the ground as they turn.
uniform int actor_kind = 0;
uniform bool night = false;
global uniform vec4 gas_sun;
uniform vec3 joints[17];
OBJECT_VALUE vec2 grade = vec2(0.0);
uniform float lift = 0.0;
varying vec2 offset;
varying vec2 local;
varying vec2 local_light;
varying vec2 extents;

void vertex() {
	vec2 right = normalize(MODEL_MATRIX[0].xz);
	vec2 back = vec2(-right.y, right.x);
	extents = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	vec2 light = -normalize(gas_sun.xz);
	local_light = vec2(dot(light, right), dot(light, back));
	local = VERTEX.xz * extents * 2.0;
	if (actor_kind == 1) {
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		local = VERTEX.xz * 2.36;
#else
		local = VERTEX.xz * (4.12 + lift * 0.52) + local_light * (0.67 + lift * 0.55);
#endif
	} else if (actor_kind == 0) {
		local = VERTEX.xz * 2.35 + local_light * 0.55;
	}
	offset = right * local.x + back * local.y;
	vec3 world = MODEL_MATRIX[3].xyz + vec3(offset.x, dot(offset,grade), offset.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 line = b - a;
	float t = clamp(dot(p - a, line) / max(dot(line, line), 0.00001), 0.0, 1.0);
	return length(p - a - t * line);
}

vec2 project_joint(int index) {
	vec3 joint = joints[index];
	return joint.xz + local_light * (joint.y + lift) * clamp(length(gas_sun.xz)/max(gas_sun.y,.19),.52,1.08);
}

float soft_box(vec2 p, vec2 half_size, float softness) {
	float d = length(max(vec2(0.0), abs(p) - half_size + 0.17)) - 0.17;
	return 1.0 - smoothstep(0.0, softness, d);
}

void fragment() {
	float contact;
	float shade;
	if (actor_kind == 2) {
		vec2 wheels = extents * vec2(0.69, 0.78);
		contact = soft_box(local, wheels - 0.05, 0.37) * 0.74;
		shade = soft_box(local - local_light * 0.75, wheels + 0.06, 0.18);
	} else if (actor_kind == 1) {
		// Project articulated limbs onto the pavement independently of the
		// near-field ambient occlusion, which stays directly under the shoe.
		float soft = 0.012 + 0.037 * lift;
		float chest = segment(local, project_joint(0), project_joint(1)) - 0.184;
		float head = length(local - project_joint(2)) - 0.149;
		float neck = segment(local, project_joint(1), project_joint(2)) - 0.079;
		float silhouette = min(chest, min(head, neck));
		contact = 0.0;
		for (int i = 3; i < 17; i += 7) {
			float thigh = segment(local, project_joint(i), project_joint(i + 1)) - 0.093;
			float calf = segment(local, project_joint(i + 1), project_joint(i + 2)) - 0.075;
			float foot = segment(local, project_joint(i + 2), project_joint(i + 3)) - 0.074;
			float arm = segment(local, project_joint(i + 4), project_joint(i + 5)) - 0.082;
			float hand = segment(local, project_joint(i + 5), project_joint(i + 6)) - 0.066;
			silhouette = min(silhouette, min(min(thigh, calf), min(foot, min(arm, hand))));
			// Treat the heel and toe as separate contacts. A planted toe
			// should not leave a dark outline under the rising heel.
			vec3 ankle=joints[i+2];
			vec3 toe=joints[i+3];
			vec2 span=toe.xz-ankle.xz;
			float u=clamp(dot(local-ankle.xz,span)/max(.00001,dot(span,span)),-.21,1.1);
			float distance=length(local-ankle.xz-u*span);
			float height=max(0.,lift+mix(ankle.y-.098,toe.y-.052,u));
			float width=.049+.014*smoothstep(.19,.81,u);
			float sole=1.-smoothstep(width*.72,width+.029+.41*height,distance);
			float penumbra=1.-smoothstep(.009,width+.146+.64*height,distance);
			contact+=sole*.67*exp(-22.*height)+penumbra*.40*exp(-8.*height);
		}
		contact += 0.159 * exp(-5.4 * dot(local, local) - 3.0 * lift);
		contact = min(contact, 0.978);
		soft += 0.033 * smoothstep(0.03, 1.1, dot(local, local_light));
		shade = (1.0 - smoothstep(-soft, soft, silhouette)) * (1.0 - 0.29 * lift);
	} else {
		float small = 0.70;
		vec2 floor_uv = local / small;
		float shoe = length((vec2(abs(floor_uv.x), floor_uv.y) - vec2(0.23, -0.045)) * vec2(1.25, 0.91));
		float pool = length(floor_uv * vec2(0.85, 1.27));
		contact = (1.0 - smoothstep(0.06, 0.28, shoe)) * 0.47 + (1.0 - smoothstep(0.19, 0.77, pool)) * 0.46;
		vec2 heading = -normalize(gas_sun.xz);
		vec2 projected = vec2(dot(offset, heading), dot(offset, vec2(-heading.y, heading.x))) / small;
		float body = length((projected - vec2(0.94, 0.0)) * vec2(0.56, 1.0)) - 0.49;
		float crown = length(projected - vec2(1.78, 0.0)) - 0.29;
		float legs = length((projected - vec2(0.36, 0.0)) * vec2(0.60, 1.0)) - 0.31;
		shade = 1.0 - smoothstep(-0.05, 0.11, min(min(body, crown), legs));
	}
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// The moving model casts its own shadow. Keep a small contact patch
	// directly under the shoe, including during a jump or in deep shade.
	ALBEDO = vec3(0.005, 0.003, 0.019);
	ALPHA = contact * 0.867;
#else
	ALBEDO = vec3(0.065, 0.035, 0.149);
	ALPHA = max(contact, shade * (night ? 0.13 : 0.50));
#endif
}
