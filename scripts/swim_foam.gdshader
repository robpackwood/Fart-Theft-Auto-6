shader_type canvas_item;
render_mode unshaded, blend_add;
varying flat vec4 pulse;

void vertex(){
	pulse=INSTANCE_CUSTOM;
}

// Add a scalar crest, bubble coverage and tracer dye. The ocean derives
// the two normal components after contributions from all actors combine.
void fragment(){
	vec2 q=2.*UV-1.;
	float age=pulse.x;
	float strength=pulse.y*(1.-smoothstep(.17,1.,age));
	float height;
	float white;
	if(pulse.z<.5){
		float root=.194+.529*age;
		float v=abs(q.y)-root;
		float fall=1.-smoothstep(.07,1.,abs(q.x));
		float width=.247-.098*age;
		float wing=exp(-v*v/(width*width));
		float core=exp(-q.y*q.y*6.)*(1.-age);
		height=(.213*wing+.084*core)*fall;
		white=(.218*wing+.183*core)*fall;
	}else{
		bool hand=pulse.z<1.5;
		float distance_from_hit=length(q);
		float radius=.147+.77*(1.-exp(-age*(hand?8.4:5.7)));
		float front=distance_from_hit-radius;
		float rim=exp(-front*front*52.);
		float core=exp(-distance_from_hit*distance_from_hit*6.56)*(1.-age);
		height=(.333*rim+.162*core)*(1.-smoothstep(.89,1.,distance_from_hit));
		white=(.467*rim+.753*core)*(hand?1.-smoothstep(.07,.574,age):1.);
		if(pulse.z>2.5)white*=1.15;
	}
	COLOR=vec4(vec3(height,white,white*pulse.w)*strength,1.);
}
