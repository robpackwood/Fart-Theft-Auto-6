shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
uniform float clock;
varying flat float fade;

void vertex() {
	float t=max(clock-INSTANCE_CUSTOM.r,0.);
	vec3 velocity=INSTANCE_CUSTOM.yzw;
	float life=.22+.052*velocity.y;
	fade=1.-smoothstep(.03,life,t);
	vec3 flight=velocity*t-vec3(0.,7.4*t*t,0.);
	vec3 world=(MODEL_MATRIX*vec4(VERTEX*fade,1.)).xyz+flight;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
}

void fragment() {
	vec2 p = abs(UV - 0.5) * 2.0;
	float hot = (1.0 - smoothstep(0.0, 1.0, p.x)) * (1.0 - smoothstep(0.0, 1.0, p.y));
	ALBEDO = mix(vec3(1.0, 0.32, 0.025), vec3(1.0, 0.89, 0.52), hot);
	ALPHA = hot * fade * 0.85;
}
