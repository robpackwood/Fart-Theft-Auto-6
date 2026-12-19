shader_type spatial;

uniform sampler2D finish_map : repeat_enable,filter_linear_mipmap;
uniform bool wet = false;
varying vec3 wheel_at;
varying vec3 wheel_normal;

void vertex() {
	wheel_at = VERTEX;
	wheel_normal = NORMAL;
}

void fragment() {
	vec2 face = wheel_at.xz / 0.38;
	float radius = length(face);
	float front = smoothstep(0.55, 0.9, abs(wheel_normal.y));
	float angle = atan(face.y, face.x);
	float vent_axis = abs(sin(angle * 2.5));
	float vents = smoothstep(0.58, 0.64, radius) * (1.0 - smoothstep(0.77, 0.82, radius));
	vents *= (1.0 - smoothstep(0.42, 0.58, vent_axis)) * front;
	float inner_lip = 1.0 - smoothstep(0.008, 0.029, abs(radius - 0.865));
	float outer_lip = smoothstep(0.89, 0.98, radius);
	float pixel_width = max(fwidth(radius), 0.001);
	float tooling = sin(radius * 270.0) * 0.025 * (1.0 - smoothstep(0.006, 0.025, pixel_width));
	float residue = texture(finish_map,face*0.57).r;
	float dirt = smoothstep(0.41,0.72,radius)*smoothstep(0.19,0.81,residue)*(0.68+0.32*vent_axis);
	float bolt_sector = TAU / 5.0;
	float bolt_angle = floor(angle / bolt_sector + 0.5) * bolt_sector;
	vec2 bolt_center = vec2(cos(bolt_angle), sin(bolt_angle)) * 0.51;
	vec2 bolt = face - bolt_center;
	float socket = (1.0 - smoothstep(0.057, 0.063 + pixel_width, length(bolt))) * front;
	vec2 hex = abs(bolt);
	float hex_edge = max(hex.x, dot(hex, vec2(0.5, 0.866)));
	float nut = (1.0 - smoothstep(0.031, 0.039 + pixel_width, hex_edge)) * socket;
	float hub_ring = (1.0 - smoothstep(0.005, 0.012 + pixel_width, abs(radius - 0.438))) * front;
	float scuff_arc = smoothstep(0.48, 0.85, sin(angle * 3.0 + 0.5));
	float scuff = scuff_arc * outer_lip * front * smoothstep(0.3, 0.8, sin(radius * 310.0 + sin(angle * 32.0) * 1.7));
	scuff *= 1.0 - smoothstep(0.012, 0.036, pixel_width);
	vec3 alloy = mix(vec3(0.30, 0.34, 0.38), vec3(0.24, 0.19, 0.14), dirt * 0.34);
	alloy += vec3((inner_lip * 0.08 + outer_lip * 0.11 + tooling) * front);
	alloy += vec3(hub_ring * 0.08 + scuff * 0.13);
	float recess = max(vents * 0.91, socket * 0.82);
	vec3 face_color = mix(alloy * (wet ? 0.86 : 1.0), vec3(0.034, 0.037, 0.038), recess);
	ALBEDO = mix(face_color, vec3(0.39, 0.42, 0.45), nut);
	METALLIC = mix(mix(0.72, 0.28, recess), 0.83, nut);
	ROUGHNESS = mix((wet ? 0.26 : 0.38) + dirt * 0.15 + scuff * 0.23, 0.70, recess * (1.0 - nut));
}
