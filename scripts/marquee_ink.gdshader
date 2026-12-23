shader_type canvas_item;

// Keep the logo's painted lines. Narrow glints catch only its bright ink.
uniform float sweep = -1.0;
uniform bool emblem = false;
varying vec2 strip_uv;

void vertex(){
	strip_uv = VERTEX / vec2(356.0,55.0);
}

void fragment(){
	vec2 p = emblem ? UV : strip_uv;
	vec4 ink = COLOR;
	float ray = p.x + p.y*(emblem ? 0.33 : 0.082) - sweep;
	float glint = 1.0 - smoothstep(0.0,0.108,abs(ray));
	glint += 0.3*(1.0-smoothstep(0.0,0.018,abs(ray+0.136)));
	if(emblem){
		float paint = smoothstep(0.29,0.76,dot(ink.rgb,vec3(0.34,0.57,0.09)));
		ink.rgb += glint * paint * vec3(0.25,0.36,0.52);
	}else{
		ink.rgb *= mix(vec3(1.025,1.10,1.14),vec3(1.0,0.85,0.46),p.y);
		ink.rgb += (0.30*glint + 0.38*(1.0-smoothstep(0.,.037,p.y)))*vec3(0.22,0.60,0.99);
		float halftone = 1.0-smoothstep(.09,.29,length(fract(p*vec2(71.,11.)+vec2(p.y*6.0,0.0))-.5));
		ink.rgb -= halftone*smoothstep(0.42,0.93,p.x)*vec3(.02,.082,.055);
	}
	COLOR = ink;
}
