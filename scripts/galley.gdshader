shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 paint = vec3(.91,.15,.12);
uniform float clock = 0.;
uniform float pressure = 0.;
uniform float impulse = -1.;
uniform float power = 0.;
varying vec3 local;
varying vec3 normal_local;
varying vec3 stage;
varying float flame;

void vertex(){
	float tag=UV.x;
	flame=0.;
	if(tag>9.5 && tag<11.5){
		float shake=pow(pressure,3.);
		float lift=max(0.,impulse*(1.-impulse))*4.;
		float lean=.071*sin(clock*50.)*shake+power*lift*(.45+.14*sin(6.*impulse));
		mat2 rot=mat2(vec2(cos(lean),sin(lean)),vec2(-sin(lean),cos(lean)));
		VERTEX.xy=rot*(VERTEX.xy-vec2(0.,.144))+vec2(-.038*power*lift,.144+.015*shake+.288*power*lift);
		NORMAL.xy=rot*NORMAL.xy;
	}
	if(tag>12.5 && tag<13.5){
		float t=clamp(impulse,0.,1.);
		vec2 d=vec2(cos(UV.y),sin(UV.y));
		VERTEX.xz+=d*t*(.076+.109*sin(UV.y*3.))*power;
		VERTEX.y+=power*4.*t*(1.-t)*(.159+.055*sin(UV.y*4.));
	}
	if(abs(tag-8.)<.5){
		float f=.71+.17*cos(clock*29.+UV.y*7.)+.11*sin(clock*40.-UV.y*13.);
		flame=(VERTEX.y+.024)*20.;
		VERTEX.y=(VERTEX.y+.024)*f*(.46+pressure*1.43)-.024;
		VERTEX.xz+=vec2(sin(UV.y*6.+clock*21.),cos(UV.y*4.-clock*17.))*.005*flame;
	}
	local=VERTEX;
	normal_local=NORMAL;
	stage=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float box_light(vec3 v,float y,float width){
	float q=max(abs(v.y-y)-width,abs(v.x)-.72);
	return 1.-smoothstep(.0,.023,q);
}
void fragment(){
	float id=UV.x;
	vec3 n=normalize(normal_local)*(FRONT_FACING?1.:-1.);
	vec3 v=normalize(mat3(INV_VIEW_MATRIX)*VIEW);
	vec3 ref=reflect(-v,n);
	vec3 p=stage;
	vec3 col=COLOR.rgb;
	vec2 uv=local.xz+local.y*vec2(.74,1.);
	float dust=texture(grain,uv*3.7).r-.5;
	float polish=texture(grain,vec2(uv.x*.52,uv.y*78.)).r-.5;
	float metal=float(abs(id-2.)<.5||abs(id-11.)<.5||abs(id-5.)<.5);
	float gloss=(id<.5||abs(id-6.)<.5)?.09:.49;
	float shade=1.;
	if(abs(id-4.)<.5){
		vec2 grid=(p.xy-vec2(.09,.884))*vec2(5.56,10.6);
		vec2 joint=abs(fract(grid)-.5);
		float seam=max(joint.x,joint.y);
		float cell=fract(dot(floor(grid),vec2(.241,.334)));
		col=mix(col,vec3(.72,.079,.053),float(grid.y>3.&&grid.y<4.)*step(.5,fract(dot(floor(grid),vec2(.5)))));
		col*=.87+.16*cell+.057*dust;
		col=mix(col,vec3(.36,.29,.246),smoothstep(.453,.49,seam));
		col+=vec3(.114)*smoothstep(.417,.461,seam)*(1.-smoothstep(.461,.48,seam));
		shade*=.52+.48*smoothstep(1.05,1.31,p.y);
		shade*=.75+.25*smoothstep(.0,.095,max(abs(p.x)-.448,abs(p.y-1.396)-.18));
	}
	if(abs(id-5.)<.5){
		float a=abs(mod(p.x+.26,.52)-.26);
		shade*=.19+.81*smoothstep(.17,.34,length(vec2(a,p.z)));
		shade*=.42+.58*smoothstep(-.54,-.31,p.z);
	}
	if(abs(id-6.)<.5)col+=vec3(.079*dust);
	if(abs(id-7.)<.5)col*=.95+.13*sin(uv.y*360.+dust*7.)+.123*dust;
	if(abs(id-12.)<.5||abs(id-10.)<.5){
		col=paint*mix(.51,1.09,smoothstep(.0,.175,local.y));
		col*=.94+.08*n.y+.067*dust;
		shade*=1.-.12*smoothstep(.092,.143,local.y)*(1.-smoothstep(.143,.163,local.y));
		gloss=.62;
	}

	vec3 key=normalize(vec3(-.38,1.,.58));
	float diffuse=max(0.,dot(n,key));
	float edge=pow(1.-max(0.,dot(v,n)),3.);
	vec3 tint=.31*vec3(.87,.79,.91)+diffuse*vec3(.84,.726,.56)+vec3(.16,.198,.242)*max(n.x,0.)+.096*max(n.z,0.);
	// Strip reflections in the enamel and lamps above the pass.
	float lamp=box_light(ref,.74,.045)+box_light(ref,.575,.018)*.78;
	lamp+=.72*pow(max(.0,dot(ref,key)),91.);
	lamp+=.57*pow(max(.0,dot(ref,normalize(vec3(.95,.14,.33)))),44.);
	vec3 rgb=col*tint;
	if(abs(id-12.)<.5||abs(id-10.)<.5){
		// A second colour falls across the flanks from the neighbour.
		vec3 other=(p.x<.0)?vec3(1.,.28,.18):vec3(1.,.78,.08);
		if(abs(p.x)>.26) other=vec3(.06,.83,.76);
		float facing=abs(p.x)<.735?abs(n.x):.0;
		rgb+=.21*other*pow(facing,5.)+.04*dust;
	}
	vec3 brass=mix(vec3(1.,.932,.84),col,metal*.44);
	float studio=.47+.29*cos(9.*ref.y)+.17*sin(24.*ref.x)+.14*sin(18.*ref.y);
	rgb=mix(rgb,col*studio+.067+.081*polish,.68*metal);
	rgb+=brass*((gloss+.43*metal)*(.09*edge+.68*lamp+.081*studio));
	if(abs(id-12.)<.5)rgb+=vec3(.12,.24,.5)*(1.-smoothstep(.0,.066,local.y))*(.3+pressure);
	if(abs(id-3.)<.5)rgb=col*1.44;
	if(abs(id-8.)<.5)rgb=mix(vec3(.13,.29,.97),vec3(.36,.77,1.),flame)*(1.+pressure*.38);
	if(id>12.5&&power<.88)discard;
	shade*=clamp(1.062-.16*abs(p.x)-.06*abs(p.z),.64,1.);
	ALBEDO=art_color(max(rgb*shade,vec3(.0)));
}
