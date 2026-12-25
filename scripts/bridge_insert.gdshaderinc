// The bearing post and the ornamental casting travel in one sheared
// local frame. Use the centre of the bay, never a triangle corner, for
// the handoff. The projection also works in the orthographic tests.
float insert_mix(mat4 mv,mat4 proj,float height) {
	vec4 center=mv*vec4(.0,.57,.0,1.);
	float size_m=2.*abs((proj*center).w)/max(.0001,height*abs(proj[1][1]));
	return smoothstep(.005,.0105,size_m);
}

const float STAY_PITCH=.032;
// Metres per pixel at a hanger foot. Both ropes and the simplified
// bar share this same attachment in the original Blender assembly.
float stay_pixel(mat4 mv,mat4 proj,float height,vec3 point){
	vec4 clip=proj*mv*vec4(point,1.);
	return 2.*abs(clip.w)/max(.0001,height*abs(proj[1][1]));
}
