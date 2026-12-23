shader_type canvas_item;
render_mode unshaded;

void fragment(){
	vec2 p = vec2(FRAGCOORD.x + FRAGCOORD.y, FRAGCOORD.y - FRAGCOORD.x) / 8.0;
	float d = length(fract(p) - 0.5);
	float r = 0.29 * smoothstep(0.04,0.93,UV.x);
	COLOR.a *= 1.0-smoothstep(r-0.085,r+0.05,d);
}
