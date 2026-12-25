shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"

uniform sampler2D oxide : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brick : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brushed : filter_linear_mipmap_anisotropic, repeat_enable;
global uniform vec4 gas_sun;
global uniform vec4 gas_front;
global uniform vec4 gas_air;
global uniform vec3 gas_sky;
global uniform vec3 gas_horizon;
uniform float motor=.0;
varying vec3 p;
varying vec3 facing;
varying flat float lot;

void vertex() {
	// The belt-driven impeller stays underneath the stationary guard.
	// Use the same simulation clock as the wall fans, including pauses.
	if(abs(UV2.x-11.)<.1){
		float t=motor+MODEL_MATRIX[3].x;
		mat2 turn=mat2(vec2(cos(t),sin(t)),vec2(-sin(t),cos(t)));
		VERTEX.xz=turn*VERTEX.xz;
		NORMAL.xz=turn*NORMAL.xz;
	}
	// The rolled edge catches a breeze while the housing stays attached.
	if(abs(UV2.x-8.)<.1 && VERTEX.z>.33 && VERTEX.y<.65) {
		float ripple=sin(7.*gas_air.x+5.*VERTEX.x+3.*VERTEX.z);
		float drag=smoothstep(.33,.895,VERTEX.z);
		VERTEX.y+=.009*drag*ripple;
		NORMAL.y+=.015*drag*ripple;
	}
	p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	facing = MODEL_NORMAL_MATRIX * NORMAL;
	lot = fract(dot(floor(MODEL_MATRIX[3].xz/23.),vec2(.1531,.3937)));
}

void fragment() {
	int slot=int(UV2.x+.5);
	if(slot==11)slot=3;
	vec3 n=normalize(facing);
	vec2 pos=abs(n.y)>.7?p.xz:vec2(abs(n.x)>.7?p.z:p.x,-p.y);
	vec3 scale=texture(oxide,pos*vec2(.91,.488)+lot).rgb;
	vec3 grain=texture(brushed,pos*vec2(2.71,.93)-lot).rgb;
	float damp=clamp(gas_front.y,0.,1.)*smoothstep(-.44,.61,n.y+.47*grain.g);
	vec3 base=art_color(COLOR.rgb);
	float rough=.63;
	float metal=.12;
	float sheen=.0;
	EMISSION=vec3(.0);
	float exposure=.25+.75*max(.0,n.y);
	float edge=clamp(.82*scale.r+.32*grain.g+.09*lot+.13*exposure,.0,1.);
	float stain=smoothstep(.46,.85,edge)*smoothstep(.14,.62,scale.g);
	if(slot<=3){
		metal=slot==1?.29:(slot==2?.69:.78);
		rough=slot==3?.39:.52;
		sheen=.061;
		float pits=slot==3?.18*stain:stain*(slot==2?.82:.61);
		base*=.91+.16*grain.r+.14*scale.g;
		base=mix(base,art_color(mix(vec3(.27,.149,.108),vec3(.655,.319,.176),scale.b)),pits);
		metal*=1.-pits;
		rough+=.34*pits;
	} else if(slot==4 || slot==9){
		// Stone abrades above the cornice and darkens below a drip edge.
		metal=.0;
		base*=.89+.25*scale.g+.17*grain.r-.24*stain;
		rough=.84;
		if(slot==9){
			vec3 kiln=texture(brick,pos*.435+vec2(lot,.067)).rgb;
			base=mix(base,kiln,.69)*(.87+.21*grain.g);
		}
	} else if(slot==5){
		metal=.71;
		sheen=.14;
		rough=.33+.22*scale.r;
		base=mix(base,art_color(vec3(.256,.462,.413)),stain*.79);
	} else if(slot==6){
		metal=.33;
		rough=.184;
		sheen=.28;
	} else if(slot==7){
		EMISSION=base*city_supply(p)*(.11+2.92*(1.-smoothstep(.01,.43,gas_sun.w)));
		rough=.29;
	} else if(slot==12){
		metal=.41;
		rough=.535;
		sheen=.089;
		// Island bins are painted in small batches. Oxidation appears
		// near chipped corners and below the fork pockets.
		base=mix(base,base*vec3(1.07,.756,1.31),step(.52,lot));
		base*=.81+.16*grain.b+.19*scale.r;
		base=mix(base,art_color(vec3(.45,.227,.137)),stain*.69);
	} else if(slot==13){
		rough=.68+.14*grain.b;
		metal=.044;
		base*=.73+.36*scale.g;
	} else if(slot==14 || slot==15){
		rough=slot==14?.86:.73;
		metal=.01;
		vec3 fibre=texture(oxide,pos*vec2(.643,3.82)).rgb;
		base*=.71+.27*grain.r+.22*fibre.g+.16*scale.b;
		if(slot==15)base*=.84+.26*fibre.r;
		base*=1.-(slot==14?.435:.29)*damp;
	} else if(slot==10) {
		metal=.0;
		rough=.89;
		BACKLIGHT=base*.25;
	} else {
		metal=.0;
		rough=.74;
		base*=.87+.26*grain.r;
	}
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float rim=pow(1.-max(.0,dot(NORMAL,VIEW)),3.);
	vec3 bounce=art_color(mix(gas_horizon,gas_sky,smoothstep(.09,.81,ray.y)));
	EMISSION+=bounce*(sheen+.037*damp)*(.31+rim)*smoothstep(-.39,.42,ray.y);
	ALBEDO=base*(1.-.123*damp);
	ROUGHNESS=clamp(rough+.15*(grain.b-.5)-.27*damp,.15,.91);
	METALLIC=metal;
}
