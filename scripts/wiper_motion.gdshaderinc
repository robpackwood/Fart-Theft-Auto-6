// Windscreen space uses metres across the car and up the tilted pane.
// The projected blade and the wet glass use exactly the same linkage.
uniform vec4 sweep_fit[15];
uniform vec4 sweep_tilt[15];
OBJECT_VALUE vec4 windscreen OBJECT_SLOT(4) = vec4(.0);
const float PARKED=.071;

float arm_angle(float t,float limit){
	return mix(PARKED,limit,.5-.5*cos(TAU*min(1.,t)));
}
vec3 blade_polar(vec4 fit,int index){
	return vec3(fit.x+fit.y*float(index),.003,fit.z);
}
