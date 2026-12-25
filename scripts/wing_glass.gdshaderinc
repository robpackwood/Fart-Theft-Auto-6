#include "res://scripts/vehicle_reflection.gdshaderinc"
#include "res://scripts/object_values.gdshaderinc"

// The measured centre of the silvering in car space. On the wagon the
// two separate meshes are already centred and W carries the side.
OBJECT_VALUE vec4 wing_frame OBJECT_SLOT(5) = vec4(.0);

vec3 wing_image(vec3 p,mat3 axes,vec3 world,vec3 incident){
	float side=sign(p.x);
	vec2 q=vec2(abs(p.x),p.y)-wing_frame.xy;
	bool estate=abs(wing_frame.w)>1.5;
	if(estate){
		side=sign(wing_frame.w);
		q=vec2(p.x*side,p.y);
	}
	vec2 extent=estate?vec2(.0965,.042):wing_frame.w>.5?vec2(.08,.049):vec2(.123,.055);
	vec2 shape=q/extent;
	// The passenger glass has a tighter radius. Both optical axes follow
	// the door hinge, pitch and body roll independently of the camera.
	vec3 right=estate?normalize(axes[0]):normalize(-axes[2]);
	vec3 back=estate?normalize(axes[2]):normalize(axes[0]);
	vec3 up=normalize(axes[1]);
	float radius=side>.0?1.09:1.48;
	vec3 optical=normalize(back+right*side*(q.x/radius-(side>.0?.208:.147))+up*(.043+q.y/radius));
	vec3 ray=reflect(incident,optical);
	vec3 colour=avenue(ray,world,.008);
	float edge=pow(pow(abs(shape.x),2.45)+pow(abs(shape.y),2.45),1./2.45);
	float seal=smoothstep(.913,1.012,edge);
	float silver=1.-.16*dot(shape,shape)-seal*.48;
	return colour*vec3(.8,.874,.935)*silver+art_color(vec3(.024,.032,.046));
}
