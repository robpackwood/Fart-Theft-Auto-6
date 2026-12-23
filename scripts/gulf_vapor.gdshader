shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
#include "res://scripts/palette.gdshaderinc"
uniform vec3 light_end : source_color=vec3(.96,1.,.57);
uniform vec3 dark_end : source_color=vec3(.42,.63,.16);
uniform bool continuous=true;
uniform bool flash=false;
uniform sampler2D wisps : repeat_enable, filter_linear_mipmap;
uniform vec4 breeze;
global uniform vec4 gas_sun;
global uniform vec4 gas_front;
global uniform vec4 gas_air;
varying float seed;
varying float age;
varying vec2 roll;
varying flat vec2 sun;
void vertex(){
	vec3 center=vec3(MODEL_MATRIX[3].xyz);
	float r=length(MODEL_MATRIX[0].xyz);
	if(continuous){
		// Let each tower belch on its own rhythm. Both periods divide
		// evenly into the shader clock's hourly rollover.
		float tower=INSTANCE_CUSTOM.w;
		age=fract(INSTANCE_CUSTOM.x+TIME*(.09+.01*tower));
		seed=INSTANCE_CUSTOM.y;
		float size=INSTANCE_CUSTOM.z;
		float burst=max(.0,sin(INSTANCE_CUSTOM.x*TAU*4.+tower*2.07));
		burst=burst*burst*smoothstep(.04,.28,age)*(1.-smoothstep(.44,.85,age));
		float theta=seed*TAU+(size-.5)*age*5.1;
		vec2 curl=vec2(cos(theta),sin(theta));
		// Apply wind in world space, after the rotated station transform.
		vec2 draft=mix(breeze.xy,breeze.zw,smoothstep(.08,.91,age));
		center.xz+=draft*(age*age*88.)+curl*(3.7+age*10.);
		center.y+=age*(80.+size*7.);
		r=(24.+size*9.)*(1.+.95*age+.43*burst);
		roll=mat2(curl,vec2(-curl.y,curl.x))*(UV-.5);
		sun=(VIEW_MATRIX*vec4(gas_sun.xyz,0.)).xy*vec2(1.,-1.);
	}else{
		seed=COLOR.r*34.197+COLOR.b*7.07+MODEL_MATRIX[3].x*.18;
		age=0.;
		roll=vec2(0.);
		sun=vec2(0.);
	}
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*r,0.),vec4(INV_VIEW_MATRIX[1].xyz*r,0.),vec4(INV_VIEW_MATRIX[2].xyz*r,0.),vec4(center,1.));
}
float rand2(vec2 p){return fract(sin(dot(p,vec2(17.717,63.331)))*3252.727);}
float noise2(vec2 p){
	vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(rand2(i),rand2(i+vec2(1,0)),f.x),mix(rand2(i+vec2(0,1)),rand2(i+vec2(1,1)),f.x),f.y);
}
// Swirl two frequencies of the shared seamless texture through a third.
// Staggered rolls and side-light give the curls separate silhouettes.
vec4 stack_gas(vec2 p){
	vec2 q=roll*.123+vec2(seed,seed*.78+age*.118);
	vec2 twist=vec2(texture(wisps,q).r,texture(wisps,q*1.417+.558).r)-.5;
	float fold=texture(wisps,q*1.94+twist*.059+age*vec2(.045,-.027)).r;
	float haze=texture(wisps,q*5.18+twist*.076).r;
	float n=.25*twist.x+.28*twist.y+.32*(fold-.5)+.15*(haze-.5);
	float radius=length(p);
	float vapor=1.-smoothstep(.158,.465,radius-n*.53);
	float alpha=vapor*(1.-smoothstep(.38,.5,radius))*(.64+.48*n);
	alpha*=smoothstep(.0,.065,age)*(1.-smoothstep(.42,1.,age));
	float rim=smoothstep(.2,.474,radius);
	float light=clamp(.44+.61*dot(p,sun)-.72*p.y+.26*rim+1.55*n,.0,1.);
	vec3 haze_color=mix(vec3(.147,.445,.046),vec3(.709,1.,.07),light);
	haze_color=mix(haze_color,vec3(.938,1.,.51),smoothstep(.68,1.17,light+.36*age));
	haze_color*=.89+.14*gas_sun.w+.31*gas_air.w;
	haze_color=mix(haze_color,vec3(.8,.95,.81),gas_front.z*.21);
	return vec4(art_color(haze_color),alpha);
}
void fragment(){
	vec2 p=UV-.5;
	if(continuous){
		vec4 plume=stack_gas(p);
		ALBEDO=plume.rgb;
		ALPHA=plume.a;
	}else{
		// The invoice mill burst retains its own timing and hot core.
		vec2 q=p*5.5+vec2(seed,TIME*(flash?1.86:.286));
		float n=noise2(q)*.53+noise2(q*2.5)*.28+noise2(q*5.3)*.125+noise2(q*11.)*.065;
		float d=length(p)+(n-.5)*.253;
		float cloud=1.-smoothstep(.13,.462,d);
		ALBEDO=mix(dark_end,light_end,clamp(1.25-n-p.y*1.31,.0,1.));
		ALPHA=cloud*.82;
		if(flash){
			float heat=clamp(1.-d*2.28+(n-.46)*.75,0.,1.);
			ALBEDO=mix(vec3(.59,.046,.004),vec3(1.,.66,.08),smoothstep(.03,.51,heat));
			ALBEDO=mix(ALBEDO,vec3(1.,.97,.64),smoothstep(.45,.82,heat));
			EMISSION=ALBEDO*heat*.67;
			ALPHA=cloud*smoothstep(.01,.33,heat)*.91;
		}
	}
}
