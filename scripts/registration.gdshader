shader_type spatial;
#include "res://scripts/palette.gdshaderinc"

// Rows 0–799 hold a raised alphabet. The last two strips carry the city,
// permit and state motto. Take derivatives before selecting a character.
uniform sampler2D dies : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec4 first;
uniform vec4 last;
uniform float count;
uniform float wear;
uniform bool estate;
global uniform vec4 gas_sun;
varying vec3 local;

void vertex() {
	local=VERTEX;
}

void fragment(){
	float part=floor(UV.x+.5);
	vec2 p=local.xy;
	vec2 dx=dFdx(p),dy=dFdy(p);
	float pitch=max(length(dx),length(dy));
	float near_detail=1.-smoothstep(.001,.006,pitch);
	float night=1.-smoothstep(.04,.36,gas_sun.w);
	vec3 grit=texture(grain,p*5.+vec2(0.,wear)).rgb;
	float bare=float(part==3. || part==6.);
	ALBEDO=art_color(COLOR.rgb)*(.87+.23*grit.r);
	ROUGHNESS=.55-.31*bare+.09*grit.g;
	METALLIC=.83*bare;
	if(part==10.)EMISSION=art_color(vec3(1.,.931,.81))*night*1.82;
	if(part==7.){
		float cell=min(.061,.373/count);
		vec2 metric=vec2(cell,.093);
		vec2 q=(p-vec2(.0,-.005))/metric+vec2(.5*count,.5);
		float slot=floor(q.x);
		int digit=int(clamp(slot,0.,count-1.));
		int column=digit%4;
		float code=digit<4?first[column]:last[column];
		vec2 grid=vec2(mod(code,8.),floor(code/8.));
		vec2 scale=vec2(.125,.15625);
		vec2 coord=(grid+vec2(fract(q.x),1.-clamp(q.y,.0,1.)))*scale;
		vec2 rate=scale/metric*vec2(1.,-1.);
		vec4 stamp=textureGrad(dies,coord,dx*rate,dy*rate);
		float active_ink=float(q.x>=0. && q.x<count && q.y>.0 && q.y<1.);
		float cover=stamp.b*active_ink;
		vec2 slope=(stamp.rg*2.-1.)*active_ink*near_detail;
		// The axes on the front of the sheet are local X and Y.
		vec3 n=normalize(vec3(slope,1.));
		NORMAL=normalize(mat3(VIEW_MATRIX*MODEL_MATRIX)*n);
		vec2 header=vec2(.5+p.x/.468,(856.-(p.y-.049)*2220.)/1024.);
		vec2 footer=vec2(header.x,(968.-(p.y+.054)*2220.)/1024.);
		vec2 sign_scale=vec2(1./.468,-2220./1024.);
		float top=textureGrad(dies,header,dx*sign_scale,dy*sign_scale).b*float(p.y>.026);
		float bottom=textureGrad(dies,footer,dx*sign_scale,dy*sign_scale).b*float(p.y<-.044);
		float tint=1.-smoothstep(.028,.076,p.y);
		vec3 enamel=mix(vec3(.61,.811,.807),vec3(.951,.951,.868),tint);
		float sunset=1.-smoothstep(.0,.036,p.y+.067);
		enamel=mix(enamel,vec3(.986,.773,.505),sunset*.74);
		// Fine wave security printing, rolled border and inspection seal.
		float lathe=.5+.5*sin(p.y*1750.+sin(p.x*179.)*1.42+sin(p.x*51.-p.y*70.));
		enamel*=1.-.066*lathe*(1.-smoothstep(.0006,.0016,pitch));
		vec2 edge=vec2(.227,.064)-abs(p);
		float room=min(edge.x,edge.y);
		float border=1.-smoothstep(.0007,.0016+pitch*.53,abs(room));
		enamel=mix(enamel,vec3(.12,.317,.327),border*.87*near_detail);
		vec2 sticker=abs(p-vec2(.153,.049));
		float seal=1.-smoothstep(.0,.001+pitch,max(sticker.x-.021,sticker.y-.0093));
		vec3 permit=estate?vec3(.792,.318,.148):vec3(.03,.354,.36);
		enamel=mix(enamel,vec3(.074,.279,.332),max(top,bottom)*near_detail);
		enamel=mix(enamel,mix(permit,vec3(1.,.948,.79),top),seal*near_detail);
		float dirt=(.17+.29*wear)*smoothstep(.51,.79,grit.g)*(1.-smoothstep(-.001,.043,room));
		vec3 ink=vec3(.061,.138,.208);
		enamel=mix(enamel*(1.-.16*active_ink*(stamp.a-cover)*near_detail),ink,cover);
		ALBEDO=art_color(enamel)*(.941+.118*grit.r-dirt);
		ROUGHNESS=.37+.093*grit.g+.22*dirt-.095*cover;
		METALLIC=.063;
		vec2 beam=vec2((abs(p.x)-.048)*6.,(.073-p.y)*5.4);
		float spill=1./(1.+dot(beam,beam)*2.4);
		EMISSION=ALBEDO*vec3(1.,.935,.79)*night*(.138+.52*spill);
	}
}
