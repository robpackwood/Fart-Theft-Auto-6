// Trunk, leaf and border vertices use the same painted bend at a joint.
// UV2.y is extra movement at the free end of a blade.
global uniform float gas_portrait_time;
uniform vec2 crown_wind = vec2(0.0);
uniform bool wet = false;

float bend_tree(inout vec3 p, vec2 flex, mat4 model, float seconds) {
	float phase = dot(model[3].xz, vec2(0.713, 0.423));
	vec3 draft = vec3(crown_wind.x, 0., crown_wind.y);
	vec2 local = vec2(dot(draft, normalize(model[0].xyz)), dot(draft, normalize(model[2].xyz)));
	float t = gas_portrait_time >= 0. ? gas_portrait_time : seconds;
	float sway = sin(t * 1.72 + phase) + 0.31 * sin(t * 3.17 + phase);
	p.xz += (local * (0.047 + sway * 0.034) + vec2(0.022 * sway, 0.014 * cos(t + phase))) * flex.x;
	if (flex.y > 0.) {
		float flutter = sin(4.6 * t + phase + p.x * 8.36 + p.y * 7.4);
		p.y += flutter * flex.y * flex.x * (0.012 + 0.016 * length(crown_wind));
	}
	return phase;
}
