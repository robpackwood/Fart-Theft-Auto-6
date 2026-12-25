#include "res://scripts/swell.gdshaderinc"

// Moored boats rest on the filtered swell at their mooring. The moving
// hulls span a large fraction of a wavelength, so also sample the
// support under the fore and aft sections before rotating the fittings.
mat3 boat_pose(mat4 basis,int kind,float seconds,float depth_gain,out float heave){
	vec2 orbit;
	float crest;
	vec3 field=offshore_swell(basis[3].xz,seconds,offshore_gain()*depth_gain,.12,orbit,crest);
	vec2 along=normalize(basis[0].xz);
	float pitch=dot(field.xy,along)*.75;
	if(kind>=3){
		float lever=kind==4?8.29:4.92;
		vec2 keel=basis[3].xz;
		vec3 fore=offshore_swell(keel+along*lever,seconds,offshore_gain(),.18,orbit,crest);
		vec3 aft=offshore_swell(keel-along*lever,seconds,offshore_gain(),.18,orbit,crest);
		field=.4*field+.3*(fore+aft);
		pitch=(fore.z-aft.z)*(.441/lever)+(kind==3?.017:.0);
		field.z-=kind==4?.19:.087;
	}
	float roll=dot(field.xy,normalize(basis[2].xz))*.81;
	vec3 x=normalize(vec3(1.,pitch,0.));
	vec3 z=normalize(vec3(0.,roll,1.));
	vec3 y=normalize(cross(z,x));
	heave=(field.z-.09)/max(.1,length(basis[1].xyz));
	return mat3(x,y,cross(x,y));
}
