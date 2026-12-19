shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/coastal_reflection.gdshaderinc"

global uniform vec4 gas_front;
varying vec3 world_at;
void vertex(){
	world_at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	vec3 back=normalize(CAMERA_POSITION_WORLD-world_at);
	vec3 ray=vec3(-back.xy,back.z);
	float facing=abs(back.z);
	float edge=min(min(UV.x,1.-UV.x)*3.2,min(UV.y,1.-UV.y)*1.69);
	float rim=1.-smoothstep(.0,.064,edge);
	float wet=gas_front.y;
	float beads=.0;
	float light=.0;
	vec2 pane=UV*vec2(3.2,1.69);
	vec2 seed=round(MODEL_MATRIX[3].xz);
	if(wet>.005){
		// A few channels run down the pane, the smaller droplets cling.
		vec2 p=pane*vec2(35.,26.)+seed;
		float row=room_lottery(vec2(floor(p.x),12.));
		p.y-=step(.8,row)*TIME*(.43+row*wet*2.);
		vec2 box=floor(p);
		vec2 delta=fract(p)-.5;
		delta-=vec2(room_lottery(box+4.),room_lottery(box-14.))*.52-.26;
		delta.x*=1.31;
		float r=room_lottery(box);
		beads=(1.-smoothstep(.119,.204,length(delta)))*smoothstep(1.-wet*.84,1.,r);
		light=beads*max(.0,.13+delta.y*5.);
		ray.xy+=beads*delta*.3;
	}
	float dust=room_lottery(floor(pane*91.+seed));
	float frost=1.-smoothstep(.006,.011,abs(abs(pane.y-.876)-.022));
	vec3 reflection;
	if(back.z>.0){
		bool night=gas_sun.w<.01 && gas_sky.b<.24;
		reflection=gas_rt?trace_city(world_at+ray*.09,normalize(ray),.045):
			coastal_glass(world_at,ray,false,night,wet>.02);
	}else{
		// Projection of the ceiling luminaires onto the inside surface.
		vec2 at=world_at.xz+ray.xz*(2.315-world_at.y)/max(.018,ray.y);
		vec2 dist=abs(mod(at,vec2(3.45,1.59))-vec2(1.725,.795));
		float strips=1.-smoothstep(.001,.096,length(max(vec2(.0),dist-vec2(.52,.107))));
		reflection=vec3(.147,.184,.204)+vec3(1.,.85,.67)*strips*1.27*smoothstep(.03,.34,ray.y);
	}
	ALBEDO=mix(reflection,vec3(.81,.85,.83),.39*frost+.126*rim)+.6*light;
	ALPHA=clamp((back.z>.0?.22:.077)+.456*pow(1.-facing,3.)+
		.24*frost+.18*rim*(.6+dust)+beads*.46,.0,.87);
}
