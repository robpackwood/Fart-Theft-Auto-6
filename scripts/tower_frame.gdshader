shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"

global uniform vec4 gas_sun;
global uniform vec3 gas_horizon;
global uniform vec3 gas_sky;
global uniform vec4 gas_front;
uniform sampler2D cladding : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 p;
varying vec3 world;
varying vec3 f;
varying flat vec4 ink;
varying flat float height_scale;

void vertex(){
	height_scale=length(MODEL_MATRIX[1].xyz);
	// Columns stretch to their floor plate, but their header, shoe and
	// cap hardware keep the original dimensions from the Blender file.
	if(height_scale>1.38 && abs(VERTEX.y)>4.56){
		VERTEX.y=sign(VERTEX.y)*(6.-(6.-abs(VERTEX.y))/height_scale);
	}
	p=VERTEX;
	f=NORMAL;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	ink=INSTANCE_CUSTOM;
}

void fragment(){
	int type_id=int(UV2.x+.5);
	float night=1.-smoothstep(.0,.38,gas_sun.w);
	vec3 lamp=art_color(ink.rgb);
	float distance_m=distance(world,CAMERA_POSITION_WORLD);
	float far_view=smoothstep(152.,706.,distance_m);
	float weather=gas_front.y;
	float along=abs(f.x)>abs(f.z)?p.z:p.x;
	vec2 plane=abs(f.y)>.81?p.xz:vec2(along,world.y);
	vec2 aa=max(fwidth(plane),vec2(.001));
	vec3 mill=texture(cladding,plane*vec2(1.24,.416)).rgb;
	vec3 base=art_color(COLOR.rgb);
	base*=1.+(mill.r-.5)*.19-.173*mill.g;
	vec3 reflection=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec3 sky=art_color(mix(gas_horizon,gas_sky,smoothstep(.03,.71,reflection.y)));
	float fresnel=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
	float strength=.0;
	float metal=.041;
	float rough=.664;
	float up=clamp(.5+p.y/12.,.0,1.);
	float bracket=(.5-abs(.5-up))*12.*height_scale;
	float wash=exp(-bracket*.423)+.336*pow(up,4.);
	vec3 lit=vec3(0.);
	if(type_id==1 || type_id==9){
		// A precast expansion joint once per storey. Grain stays at a
		// constant size when a long column spans differently sized towers.
		float cut=abs(fract((p.y+6.)*height_scale/3.08+.5)-.5)*3.08;
		float seam=(1.-smoothstep(.016,.033+aa.y*.62,cut))*(1.-smoothstep(.025,.11,aa.y));
		base*=1.-.33*seam;
		base*=mix(vec3(.81,.852,.947),vec3(1.,.892,.711),ink.a);
		strength=.073+.741*wash;
	}else if(type_id==2 || type_id==8){
		if(type_id==8){
			float slat=fract(plane.y*5.34);
			float louvre=smoothstep(.166,.953,slat);
			float ready=1.-smoothstep(.03,.121,aa.y);
			base*=mix(.69,.31+1.52*louvre,ready);
		}
		metal=.496;
		rough=.475;
		strength=.034+.28*wash;
	}else if(type_id==5){
		lit+=sky*(.127+.451*fresnel);
		metal=.531;
		rough=.18;
		strength=.143;
	}else if(type_id==6 || type_id==7){
		// Protected light channels and short knee fixtures. Long runs
		// have opaque connectors and a brighter upper bank below the cap.
		float edge=abs(fract((p.y+6.)*height_scale/3.08+.5)-.5)*3.08;
		float joint=1.-smoothstep(.037,.056+aa.y*.38,edge);
		float gradient=.381+1.23*pow(up,5.)+.419*wash;
		gradient*=1.-.76*joint*(1.-smoothstep(.035,.117,aa.y));
		float watts=(type_id==6?.59:gradient)*(.798+.58*ink.a);
		base*=.239;
		rough=.219;
		lit+=lamp*watts*(.086+night*1.16)*(.82+.18*abs(f.y));
	}else{
		metal=type_id==3?.68:.754;
		rough=.303+.167*mill.b;
		lit+=sky*.157*fresnel;
		strength=.17+.43*wash;
	}
	float feed=city_supply(world);
	lit+=base*lamp*(strength*night)*(.427+.573*abs(f.z+f.x));
	// Hold the terminal highlights while folding fine figure into the
	// body of the extrusion in a distant view.
	ALBEDO=base*(1.-.14*weather);
	METALLIC=metal;
	ROUGHNESS=mix(rough,max(.511,rough),far_view)*(1.-weather*.31);
	SPECULAR=.367;
	EMISSION=lit*feed*(1.-.338*far_view);
}
