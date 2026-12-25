// Two wave trains turn into the shallows. Combine them before the
// nonlinear sharpening so areas of destructive interference stay low.
// UV2 carries the gradient of the local depth across this particular bay.
vec3 shoaling(vec2 base,vec2 q,float depth,float t,float bearing,float gain,
              vec2 edge,out vec2 roller,out float surf){
	float a=dot(base,vec2(.071,.089));
	float b=dot(base,vec2(.13,-.22));
	float c=depth*.26+t*.89+dot(q,vec2(.112,.146));
	float bend=1.13*sin(a)+.52*sin(b);
	float offset=165.*bearing-.198*depth-.39*t;
	vec2 side=.386*vec2(cos(offset),sin(offset));
	vec2 wave=vec2(.86,0.)+side;
	float amplitude=length(wave);
	float phase=depth*.747+t*2.74+bend+.56*sin(c)+atan(wave.y,wave.x);
	float group=.55+.45*sin(t*.64+dot(base,vec2(.038,.051)));
	float band=smoothstep(-1.,5.,depth)*(1.-smoothstep(12.,45.,depth))*gain*(.62+.38*group);
	float roll=sin(phase)-.195*cos(2.*phase);
	roller=vec2(phase*.159154943-.07,band*amplitude);
	surf=depth+1.06+.92*sin(t*1.41+bend*.59)+.33*cos(t*2.1+q.y*.47);

	// Differentiate the combined phase and amplitude along the coast.
	vec2 d_offset=165.*vec2(-base.y,base.x)/max(1.,dot(base,base))-.198*edge;
	vec2 d_bend=1.13*cos(a)*vec2(.071,.089)+.52*cos(b)*vec2(.13,-.22);
	vec2 d_phase=edge*.747+d_bend+.56*cos(c)*(.26*edge+vec2(.112,.146));
	d_phase+=d_offset*dot(wave,side)/dot(wave,wave);
	vec2 d_amp=-.86*side.y*d_offset/amplitude;
	vec2 slope=amplitude*(cos(phase)+.39*sin(2.*phase))*d_phase+roll*d_amp;
	return vec3(.27*band*slope,roll*band*amplitude);
}

float swash_height(float elevation,float surf,float depth){
	float runup=.034+.045*smoothstep(.0,2.,surf);
	float y=mix(runup,elevation-.09,smoothstep(.25,6.,depth));
	// Stay just above the wet sand on the last metre of swash.
	y=max(y,.014-.35*smoothstep(-.35,3.,depth));
	return mix(y,elevation-.09,smoothstep(3.,7.,depth));
}
