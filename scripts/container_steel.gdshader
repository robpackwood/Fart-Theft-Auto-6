shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
global uniform vec4 gas_front;
global uniform vec4 gas_sun;
uniform sampler2D oxide : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D enamel : repeat_enable,filter_linear_mipmap_anisotropic;
uniform float half_height;
uniform float half_length;

varying flat vec4 ink;
varying vec3 panel;
varying vec3 face;

void vertex(){
	ink=INSTANCE_CUSTOM;
	panel=VERTEX;
	face=NORMAL;
}

void fragment(){
	int finish=int(UV2.x+.5);
	vec3 n=normalize(face);
	float wet=gas_front.y;
	float night=1.-smoothstep(.04,.63,gas_sun.w);
	float run=abs(n.x)>.563?panel.z:panel.x;
	vec2 plane=(abs(n.y)>.72?panel.xz:vec2(run,-panel.y));
	vec2 cell=plane*vec2(.378,.284)+vec2(ink.w,ink.w*2.01);
	vec3 rust=texture(oxide,cell).rgb;
	vec3 coat=texture(enamel,plane*.843+ink.aa).rgb;
	float edge=1.-smoothstep(.027,.239,half_length-abs(panel.z));
	float shoe=1.-smoothstep(.023,.371,half_height+panel.y);
	float rim=1.-smoothstep(.0,.147,half_height-panel.y);
	float drip=smoothstep(.54,.889,rust.b);
	float crust=clamp(.12+.457*edge+.568*shoe+.17*rim,.0,1.);
	float chips=clamp(rust.g*(.51+1.17*crust)+coat.g*.81,.0,1.);
	float grit=(rust.r-.5)*.14+(coat.r-.5)*.094;
	float stain=(.129+.293*crust)*drip;
	float foot=.58+.42*smoothstep(.0,.317,half_height+panel.y);
	vec3 albedo=art_color(COLOR.rgb);
	float rough=.487;
	float metal=.264;
	vec3 light=vec3(0.);
	if(finish==1){
		// Hairline salt runs start under the door catches and header.
		float latch=min(abs(abs(panel.x)-.456),abs(abs(panel.x)-(half_length>3.?1.178:1.06)));
		float streak=(1.-smoothstep(.0,.153,latch))*step(half_length-.2,panel.z);
		stain+=streak*(.083+.27*drip);
		vec3 color=albedo*art_color(ink.rgb);
		color*=1.333+.358*(coat.b-.47)+grit;
		vec3 patina=art_color(mix(vec3(.24,.128,.076),vec3(.735,.347,.148),rust.r));
		albedo=mix(color,patina,clamp(chips+.27*stain,.0,1.));
		albedo*=1.-.23*shoe-.116*crust-stain*.57;
		albedo+=art_color(vec3(.32,.278,.201))*.126*(1.-drip)*rim;
		rough=.532+.26*chips+.089*rust.r;
		metal=.363-.27*chips;
	}else if(finish==3){
		metal=.778-.273*chips;
		rough=.328+.25*rust.g;
		albedo*=1.-stain*.733-.298*coat.g+grit*.83;
	}else if(finish==4){
		metal=.008;
		rough=.863;
	}else if(finish==7 || finish==14){
		metal=.062;
		rough=.411;
		albedo*=1.-.513*chips-.493*stain;
		light=albedo*(.014+.089*night);
	}else{
		rough=.522+.17*rust.b;
		metal=.462;
		albedo*=1.+grit;
	}
	// The stamped folds and planar locks supply the main normals. Salt
	// relief uses screen derivatives only while a chip resolves cleanly.
	float px=max(.0001,length(fwidth(plane)));
	float lift=.0019*(rust.r-.5)+.0011*coat.r-.0018*chips;
	vec3 u=cross(dFdy(VERTEX),NORMAL);
	vec3 v=cross(NORMAL,dFdx(VERTEX));
	float det=dot(u,dFdx(VERTEX));
	vec3 slope=sign(det)*(u*dFdx(lift)+v*dFdy(lift))/max(.000001,abs(det));
	float gain=1.-smoothstep(.012,.05,px);
	NORMAL=normalize(NORMAL-slope*gain*inversesqrt(1.+dot(slope,slope)*2.));
	ALBEDO=albedo*foot*(1.-wet*.229);
	ROUGHNESS=clamp(rough-.243*wet+.076*grit,.156,.912);
	METALLIC=metal;
	SPECULAR=.390;
	EMISSION=light+albedo*night*.033;
}
