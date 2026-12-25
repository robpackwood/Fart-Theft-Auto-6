shader_type spatial;
render_mode cull_disabled,depth_draw_never;

#include "res://scripts/bridge_insert.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"

global uniform vec4 gas_front;
varying flat vec3 setup;
varying float offset;

void vertex(){
	float pixel=stay_pixel(MODELVIEW_MATRIX,PROJECTION_MATRIX,VIEWPORT_SIZE.y,vec3(.0));
	vec3 bearing=CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz;
	vec2 right=normalize(vec2(bearing.z,-bearing.x)+vec2(.000001));
	float gap=abs(dot(right,MODEL_MATRIX[2].xz))*INSTANCE_CUSTOM.y;
	float radius=INSTANCE_CUSTOM.x;
	setup=vec3(radius,gap,pixel);
	// Expand a screen-facing strip around the two true cable axes.
	// The pixel coverage integral in fragment() determines its opacity.
	offset=VERTEX.x*2.*(gap+radius+1.35*pixel);
	VERTEX.xz=vec2(dot(MODEL_MATRIX[0].xz,right),dot(MODEL_MATRIX[2].xz,right))*offset;
	if(pixel<STAY_PITCH)VERTEX=vec3(.0);
}

// Integrate a triangular pixel filter over a thin cable. Its weights
// sum to one as the cable moves from one sample centre to the next.
float integral(float x){
	float p=clamp(x,-1.,1.);
	return .5+p*(1.-.5*abs(p));
}

float area(float d,float radius,float w){
	return integral((radius-d)/w)-integral((-radius-d)/w);
}

void fragment(){
	float r=setup.x;
	float gap=setup.y;
	float w=max(setup.z,fwidth(offset));
	// Subtract the common interval when one rope is behind the other.
	float a=area(offset-gap,r,w)+area(offset+gap,r,w)-area(offset,max(.0,r-gap),w);
	a=clamp(a,0.,1.);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Compensate the reduction of apparent width when a dark rope
	// is composited in linear space over a bright sky.
	a*=1.+.78*(1.-a);
#endif
	ALPHA=a;
	NORMAL=normalize(vec3(VIEW.x,VIEW.y+.238,VIEW.z));
	ALBEDO=art_color(vec3(.251,.317,.379))*(1.-gas_front.y*.19);
	SPECULAR=.146;
	ROUGHNESS=.78;
	METALLIC=.241;
}
