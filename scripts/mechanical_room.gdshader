shader_type spatial;

#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"

global uniform vec4 gas_sun;
global uniform vec4 gas_front;
global uniform vec3 gas_horizon;
global uniform vec3 gas_sky;
uniform sampler2D brightwork : repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 point;
varying vec3 local;
varying vec3 face;
varying flat vec4 tint;

void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	local=VERTEX;
	face=NORMAL;
	tint=INSTANCE_CUSTOM;
}

// A lens and its sheet-metal backing cover one continuous surface.
// Integrate over both edges of the milky glass at the actual pixel size.
float lens(float offset,float half_height,float pixel){
	float w=max(.009,1.13*pixel);
	return smoothstep(-w,w,half_height-offset)-smoothstep(-w,w,-half_height-offset);
}

void fragment(){
	int part=int(UV2.x+.5);
	float night=1.-smoothstep(.022,.48,gas_sun.w);
	float wet=gas_front.y;
	bool side=abs(face.x)>abs(face.z);
	vec2 plane=abs(face.y)>.79?point.xz:vec2(side?point.z:point.x,point.y);
	vec2 aa=max(vec2(.0001),fwidth(plane));
	float clip_w=abs((PROJECTION_MATRIX*vec4(VERTEX,1.)).w);
	float metre=2.*clip_w/max(.0001,VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1][1]));
	float pixel=max(metre,fwidth(local.y));
	vec3 patina=texture(brightwork,plane*vec2(.66,.39)).rgb;
	vec3 metal=art_color(COLOR.rgb);
	vec3 lamp=art_color(tint.rgb);
	vec3 light=vec3(0.);
	float alloy=part==4?.02:(part==2?.39:.68);
	float rough=part==5?.311:.55;
	float band=.0;
	float width=.0;
	float distance_m=distance(CAMERA_POSITION_WORLD,point);
	if(part>=11){
		float pitch=part==13?4.96:6.21;
		float slat=fract(pitch*local.y);
		float grille=1.-smoothstep(.27,.86,pixel*pitch);
		float div=abs(fract(plane.x*1.61)-.5);
		float post=1.-smoothstep(.007,.021+aa.x*.61,div);
		float slots=mix(.84,.29+smoothstep(.12,.84,slat),grille);
		metal*=mix(slots,1.75,post*(1.-smoothstep(.037,.115,aa.x)));
		rough=.61;
		if(part==11){
			float y=local.y-2.12;
			band=lens(y-1.12,.092,pixel)+lens(y,.092,pixel)+lens(y+1.12,.092,pixel);
			width=min(abs(y),abs(abs(y)-1.12));
		}else if(part==12){
			width=abs(local.y-4.412);
			band=lens(local.y-4.412,.089,pixel);
		}else if(part==13){
			width=abs(local.y-5.787);
			band=lens(local.y-5.787,.109,pixel);
		}
		if(part<14){
			float falloff=1.-smoothstep(.048,.51+pixel*.31,width);
			float joint=abs(fract(plane.x*.81)-.5);
			float clip=1.-smoothstep(.003,.012+aa.x,joint);
			float glow=band*(1.-.61*clip*(1.-smoothstep(.016,.058,aa.x)));
			if(part==11)glow*=1.-smoothstep(.055,.191,metre);
			light+=lamp*(night*.134*falloff+glow*(.059+night*1.38))*(1.-abs(face.y));
			metal=mix(metal,vec3(.421,.464,.468),band*.74);
		}
	}else if(part==5){
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		vec3 sky=art_color(mix(gas_horizon,gas_sky,smoothstep(.047,.61,ray.y)));
		light+=sky*(.077+.563*pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.));
	}
	// Soft pools from the channel above and the deck wash below.
	// Use the same lighting layout for the blades and the backing, so a
	// distant run keeps its bounce when the individual louvres resolve.
	float centre=local.y-2.12;
	float from_lens=tint.a<.25?min(abs(centre),abs(abs(centre)-1.12)):abs(local.y-(tint.a<.75?4.412:5.787));
	float throw_m=exp(-3.91*from_lens);
	float flare=1.-smoothstep(.17,2.38,local.y);
	vec3 steel=vec3(.35,.57,.83);
	float recess=clamp(dot(metal,vec3(.86)),.0,1.);
	float response=.019+.136*recess;
	light+=response*night*(.36*steel+1.18*lamp*throw_m+steel*flare*1.071);
	light+=metal*night*(.057+.084*abs(face.y));
	// The bands and the backing must agree at low coverage. Otherwise a
	// single highlight vanishes when the camera ray hits a thin fin.
	if(tint.a<.25 && metre>.055){
		float bank=lens(centre-1.12,.092,metre)+lens(centre,.092,metre)+lens(centre+1.12,.092,metre);
		float reach=.71+.21*(1.-smoothstep(.037,.274,metre));
		light+=lamp*(.059+night*1.12)*bank*smoothstep(.055,.191,metre)*reach;
	}
	float grit=patina.r*.17-patina.g*.23;
	metal*=1.+grit;
	metal*=mix(vec3(1.),lamp,.27);
	if(part==4 || part==5 || part==3){
		float uplight=.16+.56*pow(1.-smoothstep(.0,3.72,local.y),2.);
		light+=metal*lamp*night*uplight*(1.-abs(face.y)*.8);
	}
	ALBEDO=metal*(1.-wet*.183);
	METALLIC=alloy;
	ROUGHNESS=clamp(rough+patina.b*.086+smoothstep(116.,388.,distance_m)*.21-wet*.12,.22,.88);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// Keep headroom for the metal and sky in the LDR framebuffer.
	light=light/(1.+max(light-.38,vec3(.0))*.91);
#endif
	EMISSION=light*city_supply(point)*(1.-.35*smoothstep(185.,677.,distance_m));
}
