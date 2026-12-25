shader_type spatial;
render_mode cull_disabled;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D brightwork:repeat_enable,filter_linear_mipmap_anisotropic;
#endif
#include "res://scripts/wing_glass.gdshaderinc"
#include "res://scripts/bodywork.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
varying vec3 chassis;
void vertex(){
	chassis=abs(wing_frame.w)>1.5?VERTEX:chassis_point(VERTEX,true);
	VERTEX=crush(VERTEX,true);
}
void fragment(){
	vec3 dye=COLOR.rgb;
	float polish=smoothstep(.25,.55,dye.g);
	float rim=pow(1.-abs(dot(VIEW,NORMAL)),3.);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec3 band=mix(vec3(.04,.05,.065),vec3(.48,.63,.81),smoothstep(-.11,.1,ray.y));
	float grille=1.-smoothstep(.039,.058,dye.r);
	float intake=grille*step(1.7,abs(chassis.z))*step(.166,chassis.y);
	vec2 pitch=chassis.xy*vec2(47.,65.);
	pitch.x+=mod(floor(pitch.y),2.)*.5;
	vec2 cell=abs(fract(pitch)-.5);
	float detail=1.-smoothstep(.14,.93,max(fwidth(chassis.x)*47.,fwidth(chassis.y)*65.));
	float rim_mask=smoothstep(.32,.42,max(cell.x,cell.y*.83+cell.x*.33));
	float striation=.5+.5*sin(950.*(chassis.y+chassis.x*.077));
	float weave=(striation-.5)*.14*(1.-smoothstep(.001,.012,fwidth(chassis.y)));
	ALBEDO=art_color(dye)*(1.+weave)+art_color(vec3(.118,.135,.146))*intake*rim_mask*detail;
	ROUGHNESS=mix(.49,.17,polish)-.08*rim;
	METALLIC=.14+.69*polish;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec2 sheet=vec2(chassis.x+.72*chassis.z,chassis.y-.182*chassis.z);
	vec3 alloy=texture(brightwork,sheet*1.638).rgb;
	float dirt=(1.-alloy.g)*(.273+.727*grille);
	float brush=alloy.r-.49;
	float film=alloy.b-.5;
	ALBEDO*=1.+.24*brush*polish-.299*dirt-.117*film;
	ROUGHNESS=clamp(ROUGHNESS+.11*film+.082*brush+.28*dirt,.086,.85);
#endif
	float sky=1.-smoothstep(.012,.16,abs(ray.y-.235));
	float bright=smoothstep(.24,.79,ray.y);
	float high=pow(max(0.,dot(ray,gas_sun.xyz)),64.);
	float satin=polish*(1.-grille);
	float day=clamp(gas_sun.w,.0,1.);
	float face=smoothstep(.56,.83,dye.g);
	ALBEDO*=1.-intake*(.44-.29*rim_mask*detail);
	EMISSION=band*(.018+rim*.056+satin*.21)*(1.-grille)*(.23+.77*day);
	EMISSION+=vec3(.77,.89,1.)*(.24*sky+.137*bright+.87*high*day)*satin*(.21+.46*day+.32*face);
	float access=clamp(COLOR.a,.15,1.);
	ALBEDO*=.52+.48*access;
	EMISSION*=.24+.76*access;
	AO=access;
	ROUGHNESS=clamp(ROUGHNESS+.12*(1.-access),.096,.89);
	// The two colours are the glass in the Blender and street meshes.
	vec3 dp=abs(vec3(abs(chassis.x),chassis.yz)-wing_frame.xyz);
	bool glass=distance(dye,vec3(.5961,.6824,.7529))<.012 || distance(dye,vec3(.7137,.7608,.7922))<.012;
	if(abs(wing_frame.w)>1.5 || (glass && all(lessThan(dp,vec3(.129,.062,.033))))){
		EMISSION=wing_image(chassis,mat3(MODEL_MATRIX),(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*-normalize(VIEW));
		METALLIC=.14;
		ALBEDO=vec3(.004);
		SPECULAR=.054;
		ROUGHNESS=.09;
		AO=1.;
	}
}
