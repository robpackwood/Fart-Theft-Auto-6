// Orthographic 4 x 3 metre Cycles sets shared by the front and curved bays.
// A close object moves by only a fraction of the rear wall's displacement.
global uniform float gas_portrait_time;

vec3 street_display(float stock,float variant,vec2 start,vec2 shift,float pixel,float seconds){
	float level=2.*stock;
	float flip_x=stock==10.?0.:step(.5,variant);
	vec2 direction=-shift*vec2(.235,.313333);
	vec2 far=start+direction;
	vec2 inner=1.-abs(mod(far,2.)-1.);
	vec3 room=window_layer(level,inner,pixel,flip_x).rgb;
	room*=1.-.38*smoothstep(.49,.63,max(abs(far.x-.5),abs(far.y-.5)));
	vec2 front=start+direction*.295;
	// The chrome doors and control banks are stationary. Sample the cloth
	// baked inside each seal at its new angle in physical metres. Moving
	// the sample before lookup keeps a single foreground texture fetch.
	float window_glint=0.;
	float wash=0.;
	if(stock==10.){
		vec2 at=vec2(front.x<.5?-.629:.629,1.059);
		vec2 cloth=(front-.5)*vec2(4.,3.)+vec2(0.,1.5)-at;
		float radius=length(cloth);
		if(radius<.261){
			float time=gas_portrait_time>=0.?gas_portrait_time:seconds;
			float t=time*(at.x<0.?2.31:-2.9)+variant*6.28318;
			float gain=1.-smoothstep(.126,.248,radius);
			vec2 v=cloth+vec2(.013*sin(2.*t),.021+.019*cos(t*2.))*gain;
			// Folds slide down faster near the axis, away from the drum.
			float a=t+.21*sin(t*2.+.4)+.28*gain*sin(1.4*t+5.*cloth.y);
			vec2 carried=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*v;
			wash=1.-smoothstep(.237,.26,radius);
			front+=(carried-cloth)*vec2(.25,.333333);
			vec2 sheen=cloth-vec2(-.085,.11)+.021*shift;
			sheen.x+=sheen.y*.562;
			window_glint=.22*exp(-dot(sheen*vec2(528.,2610.),sheen));
		}
	}
	vec4 display=window_layer(level+1.,front,pixel,flip_x);
	display.rgb=mix(display.rgb,display.rgb*vec3(.55,.707,.794)+vec3(.018,.064,.098)+window_glint,wash);
	return mix(room,display.rgb,display.a);
}
