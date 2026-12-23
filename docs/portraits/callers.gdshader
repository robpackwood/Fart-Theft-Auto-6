shader_type canvas_item;
render_mode unshaded;
uniform bool squeeze;
void fragment(){
	vec2 p=UV-.5;
	float angle=atan(p.y+.08,p.x+.0001);
	vec2 screen=mat2(vec2(.866,.5),vec2(-.5,.866))*p*34.;
	float tooth=length(fract(screen)-.5);
	float radius=mix(.231,.048,smoothstep(.17,.595,length(p)));
	float dots=1.-smoothstep(radius-.019,radius+.019,tooth);
	float rays=step(.56,cos(angle*18.+.72*sin(angle*6.)));
	vec3 ground=mix(vec3(1.,.80,.047),vec3(1.,.395,.114),UV.y);
	if(squeeze)ground=mix(vec3(.95,.19,.382),vec3(.51,.075,.378),UV.y);
	ground*=1.-.127*rays-.23*dots;
	vec4 actor=texture(TEXTURE,UV);
	float edge=.0;
	for(int j=0;j<12;j++){
		float a=float(j)*.52359878;
		edge=max(edge,texture(TEXTURE,UV+.014*vec2(cos(a),sin(a))).a);
	}
	float shadow=texture(TEXTURE,UV-vec2(.014,.039)).a;
	ground=mix(ground,vec3(.091,.032,.139),shadow*.86);
	ground=mix(ground,vec3(.058,.028,.117),edge);
	vec3 print_color=actor.rgb;
	float luma=dot(print_color,vec3(.282,.592,.126));
	print_color=mix(vec3(luma),print_color,1.078);
	print_color=clamp((print_color-.35)*1.061+.35,.0,1.);
	print_color+=vec3(.022,.018,.068)*(1.-luma);
	COLOR=vec4(mix(ground,print_color,actor.a),1.);
}
