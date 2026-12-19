shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;

uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform float clock=.0;
uniform float vent=.0;
uniform float heat=.0;
uniform float pop=.0;

void fragment(){
	// A rolling pair of translucent steam jets escapes the front rim.
	// Only the near half of the steam passes in front of the porcelain.
	float y=1.-UV.y;
	float x=UV.x-.5;
	vec2 adv=vec2(x,y-.41*clock);
	float a=texture(grain,adv*vec2(.85,.72)).r;
	float b=texture(grain,adv*vec2(1.27,.84)+vec2(.113*clock,-.23*clock)).r;
	float s=sin(clock*2.7-y*8.6)*y;
	float fog=.18+.82*smoothstep(.644,1.294,a+b);
	float burst=vent*1.48;
	float spread=.235+burst*.024+.068*y;
	float d=abs(x+.29*y*(a-.5)+.063*s);
	float w=.031+.127*y+.095*burst;
	float jet=1.-smoothstep(.002,w,abs(d-spread));
	jet+=burst*(1.-smoothstep(.04,.39,d))*.49;
	float border=1.-smoothstep(.338,.493,abs(x));
	float scatter=jet*border*pow(max(.0,1.-y),1.7)*smoothstep(.015,.162,y);
	float alpha=scatter*fog*(.06+.55*heat*heat+.62*burst);
	ALBEDO=mix(vec3(.97,.934,.82),vec3(.92,1.,.32),pop*.63);
	ALPHA=clamp(alpha,0.,.86);
}
