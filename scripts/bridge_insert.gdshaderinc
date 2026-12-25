// The bearing post and the ornamental casting travel in one sheared
// local frame. Use the centre of the bay, never a triangle corner, for
// the handoff. The projection also works in the orthographic tests.
float insert_mix(mat4 mv,mat4 proj,float height) {
	vec4 center=mv*vec4(.0,.57,.0,1.);
	float size_m=2.*abs((proj*center).w)/max(.0001,height*abs(proj[1][1]));
	return smoothstep(.005,.0105,size_m);
}
