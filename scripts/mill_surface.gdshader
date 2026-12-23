shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/room_hit.gdshaderinc"
#include "res://scripts/window_sets.gdshaderinc"
#include "res://scripts/night_floors.gdshaderinc"

global uniform vec4 gas_sun;
global uniform vec4 gas_front;
uniform sampler2D brick : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D clay_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sill : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float collapse = 0.;
uniform float damage = 0.;
OBJECT_VALUE float bay_id = 0.;
varying vec3 wall;
varying vec3 face;
varying flat vec3 eye;

void vertex(){
	wall=VERTEX;
	face=NORMAL;
	// Transform into the falling bay's frame. The view through the glass
	// rotates with the sash even after the building has come apart.
	eye=transpose(mat3(MODEL_MATRIX))*(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz);
}

void fragment(){
	int slot=int(UV2.x+.5);
	float night=1.-smoothstep(.03,.56,gas_sun.w);
	float rain=gas_front.y;
	float tenant=fract((bay_id+1.)*.618034+step(wall.z,0.)*.347);
	float floor_n=floor(bay_id/5.);
	float trip=.069+.274*tenant;
	float live=1.-smoothstep(trip,trip+.046,collapse);
	if(collapse>.017 && collapse<trip)live*=.53+.47*cos(collapse*105.+tenant*3.);
	if(damage>.0 && tenant<.34)live*=.09;
	float run=abs(face.x)>.64?wall.z:wall.x;
	vec2 planar=abs(face.y)>.68?wall.xz:vec2(run,-wall.y);
	vec2 tc=(planar+vec2(mod(bay_id,5.)*4.62,-floor_n*3.08))/3.08;
	vec3 patina=texture(oxide,planar*vec2(.42,.26)+tenant).rgb;
	vec3 dye=art_color(COLOR.rgb);
	vec3 glow=vec3(0.);
	float wet=rain*(.37+.63*max(0.,face.y));
	float metal=.12;
	float rough=.5;
	float stain=smoothstep(.55,.924,patina.b);
	float px=max(.0001,length(fwidth(planar)));
	float floor_shadow=1.-smoothstep(.03,.53,wall.y);
	if(slot==14){
		vec3 clay=texture(brick,tc).rgb;
		vec2 detail=texture(clay_normal,tc).rg*2.-1.;
		vec3 n=normalize(face);
		vec3 u=abs(n.x)>.64?vec3(0.,0.,1.):vec3(1.,0.,0.);
		vec3 v=abs(n.y)>.68?vec3(0.,0.,-1.):vec3(0.,1.,0.);
		vec3 relief=detail.x*u+detail.y*v;
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*relief*.57);
		float drip=1.-smoothstep(.0,.409,abs(wall.x+2.193));
		float recess=smoothstep(4.243,4.51,abs(wall.z));
		dye=mix(dye,clay,.737)*(.78+.219*recess)*(1.-.217*stain-.273*drip);
		metal=.0;
		rough=.856;
	}else if(slot==15 || slot==18){
		vec3 aggregate=texture(sill,planar*.394).rgb;
		dye*=mix(vec3(.56),vec3(1.37),aggregate)*(1.-stain*.218);
		metal=slot==15?.0:.44;
		rough=slot==15?.787:.53;
	}else if(slot==16 || slot==17){
		metal=.221;
		rough=.213;
		float grazing=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),3.);
		vec3 reflected=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float strip=smoothstep(-.13,.421,reflected.y);
		float strength=step(.239,fract(tenant*4.883));
		vec3 lamp=mix(vec3(.68,.867,1.),vec3(1.,.717,.378),step(.33,tenant));
		lamp=mix(lamp,vec3(1.,.94,.728),step(.732,tenant));
		glow=art_color(mix(vec3(.11,.178,.22),vec3(.39,.56,.718),strip));
		glow*=(.19+.81*gas_sun.w)*(.437+.65*grazing);
		if(slot==16){
			float sign_z=sign(wall.z);
			vec2 pane=vec2(.5)+vec2(wall.x*sign_z,wall.y-1.667)/vec2(3.564,1.982);
			vec3 ray=wall-eye;
			vec2 drift=vec2(ray.x*sign_z,ray.y)/max(.28,abs(ray.z));
			vec2 aa=vec2(px/1.782,px/1.982);
			vec3 span=vec3(.0,2.,tenant);
			vec3 inside=office_view(clamp(pane,vec2(.004),vec2(.996)),drift*vec2(.657,1.183),span,.51,aa);
			float power=mix(.096,.261+.674*night,strength)*live;
			// Preserve a small amount of daylight in empty rooms.
			glow+=art_color(inside)*(.086*gas_sun.w+art_color(lamp)*power*(1.-.81*grazing));
		}else{
			float band=.051+.093*strength+.051*sin(wall.y*7.86+wall.x);
			glow+=art_color(lamp)*live*band*(.347+night);
		}
		dye*=.284;
		glow*=.96-stain*.166;
	}else if(slot==8 || slot==10){
		metal=.02;
		glow=dye*live*(slot==8?1.826:1.071)*(.77+.52*night);
		rough=.357;
	}else{
		metal=slot==3?.766:.463;
		rough=slot==3?.348:.476;
		dye=mix(dye,art_color(vec3(.462,.178,.073)),patina.g*.615);
		dye*=1.+(patina.r-.5)*.212-.218*stain;
	}
	if(slot>=14){
		dye*=1.-.44*floor_shadow*(1.-step(.5,floor_n))-.154*stain;
		// Wash the reveals beneath the warm marquee and loading canopy.
		float at=floor_n*3.08+wall.y;
		float sign_w=1.-smoothstep(6.7,9.,abs((mod(bay_id,5.)-2.)*4.62+wall.x));
		float spill=(1.-smoothstep(.76,2.167,abs(at-10.16)))*sign_w;
		if(bay_id==2.)spill+=1.-smoothstep(.13,1.874,abs(at-2.18));
		glow+=dye*art_color(vec3(1.,.642,.212))*spill*live*night*step(4.23,wall.z)*1.86;
	}
	ALBEDO=dye*(1.-wet*.21);
	METALLIC=metal;
	ROUGHNESS=clamp(rough-.214*wet,.131,.93);
	SPECULAR=.421;
	EMISSION=glow+dye*night*.048;
}
