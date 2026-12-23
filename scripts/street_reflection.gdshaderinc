// World-space light from warm windows and the cool overhead sky. The
// specular band travels along the silhouette as the actor or camera turns.
// Shared by clothing, hair and faces so a profile stays coherent at night.
vec3 street_reflection(vec3 n, vec3 view, mat3 camera, float sun, float wet) {
	float dusk=1.-smoothstep(.03,.85,sun);
	float edge=1.-clamp(abs(dot(n,view)),.0,1.);
	float amber=max(.0,dot(n,camera*normalize(vec3(-.87,.39,-.28))));
	float blue=max(.0,dot(n,camera*normalize(vec3(.73,.60,-.32))));
	vec3 lights=vec3(1.,.405,.149)*amber*amber+vec3(.194,.484,1.)*blue*blue;
	return lights*(edge*edge+.039)*(.032+.48*dusk)*(.83+.29*wet);
}
