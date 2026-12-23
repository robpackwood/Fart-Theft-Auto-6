shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
global uniform vec4 gas_sun;
global uniform vec4 gas_front;
varying vec3 panel;
varying flat float surface_id;
varying flat float reach;
void vertex(){
	panel=VERTEX;
	surface_id=UV2.x;
	reach=distance(MODEL_MATRIX[3].xyz,CAMERA_POSITION_WORLD);
	COLOR.rgb=art_color(COLOR.rgb);
}
void fragment(){
	vec3 tint=COLOR.rgb;
	float rain=gas_front.y;
	float gloss=.6;
	float metal=.0;
	if(surface_id<1.5){
		// Busbars bridge six columns of silicon. Integrate the grid when
		// the cells become too narrow to distinguish from the train.
		vec2 uv=vec2(panel.x/1.31,panel.z/1.476)*vec2(6.,8.);
		vec2 dist=abs(fract(uv+.5)-.5);
		vec2 px=clamp(fwidth(uv),vec2(.001),vec2(1.));
		vec2 line=(1.-smoothstep(vec2(.004),.014+px,dist))*(1.-smoothstep(vec2(.032),vec2(.45),px));
		float silver=max(line.x,line.y*.52);
		float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
		tint=mix(tint,vec3(.119,.143,.164),silver);
		tint+=vec3(.035,.078,.127)*rim;
		gloss=.212+.09*silver-.062*rain;
		metal=.175;
		CLEARCOAT=.66;
		EMISSION=tint*(.39+.61*rim)*max(.13,gas_sun.w);
	}else if(surface_id<4.){
		metal=.72;
		gloss=.379;
	}
	ALBEDO=tint;
	METALLIC=metal;
	ROUGHNESS=mix(gloss,.58,smoothstep(45.,176.,reach));
}
