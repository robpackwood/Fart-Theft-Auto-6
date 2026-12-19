shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"

uniform sampler2D concrete:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D texture_fleck:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fabric:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool wet=false;
uniform bool interior=false;
uniform bool tail=false;
varying vec3 world;
varying vec3 local;
varying vec3 face;
varying vec3 eye;
varying flat float detail;

void vertex(){
	local=VERTEX;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=NORMAL;
	detail=UV.x;
	eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz-local;
}
float seam(float v,float w,float aa){
	return 1.-smoothstep(max(.0,w-aa),w+aa,.5-abs(fract(v)-.5));
}
void fragment(){
	vec3 n=normalize(face);
	vec3 v=normalize(eye);
	vec2 p=abs(n.y)>.7 ? local.xz : abs(n.z)>.7 ? local.xy : local.zy;
	vec3 tint=art_color(COLOR.rgb);
	vec3 speck=texture(texture_fleck,p*.773).rgb;
	float grit=dot(speck,vec3(.333));
	vec3 cement=texture(concrete,p*.266).rgb;
	float aa=max(.00001,max(length(dFdx(p)),length(dFdy(p))));
	float fine=1.-smoothstep(.013,.142,aa);
	float near=1.-smoothstep(.08,.34,aa);
	float rim=pow(1.-clamp(dot(n,v),0.,1.),3.);
	float night=1.-smoothstep(.05,.48,gas_sun.w);
	float rough=.64;
	float metal=.0;
	float hot=.0;
	vec3 reflected=vec3(0.);
	int k=int(round(detail));
	if(k==24||k==27){
		// Baked enamel, satin steel and shadow under the swaged ribs.
		float ribs=sin(p.y*89.);
		float crease=seam(p.y*14.165,.088,aa*5.);
		float grain=sin(p.y*587.+3.*grit);
		float mud=1.-smoothstep(-.24,.47,p.y+(grit-.41)*.084);
		if(k==27){
			tint*=.89+.16*grit+fine*(ribs*.162-.247*crease+.034*grain);
			rough=.32+.12*grit;
			metal=.49;
		}else{
			tint*=.966+.067*grit;
			rough=.238;
			metal=.218;
		}
		tint*=1.-mud*.22*(.31+.93*grit);
		reflected=art_color(mix(gas_horizon,gas_sky,.6))*(.12+.47*rim);
	}else if(k==25){
		vec3 bow=normalize(NORMAL+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*vec3(local.x*.084,(local.y-1.48)*.061,0.));
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,bow);
		vec3 sky=art_color(mix(gas_horizon,gas_sky,smoothstep(-.1,.46,ray.y)));
		if(gas_rt&&length(eye)<89.)sky=trace_city(world,ray,.045);
		float screen=smoothstep(1.58,2.12,p.y);
		float daylight=.16+.29*screen;
		reflected=sky*(.33+.39*rim)*(.98-.31*screen)+art_color(vec3(.084,.179,.25))*daylight;
		float dash=(1.-smoothstep(.0,.031+aa,abs(p.y-1.121)))*smoothstep(.3,.4,abs(p.x))*(1.-smoothstep(.95,1.04,abs(p.x)));
		reflected+=art_color(vec3(.166,.824,.901))*dash*.225*fine;
		rough=.119;
		metal=.34;
	}else if(k==26||k==28){
		float dot_radius=length(fract(p*(k==26?42.:97.))-.5);
		float dot_grid=1.-smoothstep(.18,.46,dot_radius);
		if(k==26){
			if(tail)tint=art_color(vec3(1.,.069,.024));
			hot=1.35+.93*night;
			tint*=.75+fine*(dot_grid-.47)*.33;
		}else{
			reflected=art_color(vec3(.15,.102,.06))*dot_grid*(1.-smoothstep(.002,.008,aa));
		}
		rough=.26;
	}else if(k==2||k==13||k==14||k==19||k==23){
		rough=.313+grit*.193;
		metal=.54;
		float stripe=sin(719.*p.y+grit*5.7);
		tint*=.918+.149*grit+stripe*.043*fine;
		if(k==13||k==19){
			float u=k==13?p.x:p.y;
			float crease=seam(u*7.97,.11,aa*3.);
			tint*=1.-fine*(crease*.29-.09*sin(u*50.1));
		}
		if(k==23)tint*=1.-.283*near*seam(p.y*7.12,.067,aa*4.);
	}else if(k==12||k==15){
		vec2 q=p*vec2(1.897,1.219);
		float joint=max(seam(q.x,.008,aa),seam(q.y,.008,aa));
		tint*=vec3(.51)+.95*cement;
		if(k==15){
			tint*=1.-joint*.44*near;
			if(COLOR.b<.4){
				float stud=length(fract(p*13.5)-.5);
				tint*=1.+fine*(.14-.28*smoothstep(.13,.22,stud));
			}
		}else{
			float pit=length(fract(q)-.156);
			tint*=1.-near*(1.-smoothstep(.024,.053+aa,pit))*.59;
		}
		rough=.79;
	}else if(k==17){
		tint=mix(tint,art_color(vec3(.109,.109,.135)),step(.5,fract((p.y+.63*p.x)*3.11))*near);
	}else if(k==18){
		float hole=max(seam(p.x*27.,.079,aa*9.),seam(p.y*27.,.079,aa*9.));
		tint*=vec3(.413+grit*.64+hole*.303*fine);
	}else if(k==20||k==21){
		float grain=texture(fabric,p*2.13).r;
		if(k==20){
			// Two-colour yarn chevrons with a staggered row of gold ticks.
			vec2 q=(abs(n.y)>.7?local.zx:p)*vec2(12.61,18.72);
			float tooth=abs(fract(q.x*.5)-.5)*2.;
			float stripe=1.-smoothstep(.074,.091+aa*12.,abs(fract(q.y+tooth*.693)-.5));
			float stitch=step(.64,fract(q.x+floor(q.y)*.53))*step(.681,fract(q.y));
			tint=mix(tint,art_color(vec3(.067,.135,.249)),stripe*.713*fine);
			tint=mix(tint,art_color(vec3(.993,.759,.37)),stitch*.52*fine);
			tint*=.529+1.12*grain;
		}else{
			float flecks=texture(texture_fleck,p*2.61).g;
			tint*=.51+.886*grain+.55*flecks;
			tint+=smoothstep(.47,.728,flecks)*fine*.114;
			tint*=1.-.36*smoothstep(.37,1.12,abs(local.x));
		}
		rough=k==20?.684:.87;
	}else if(k==22){
		tint*=.676+.19*sin(p.x*4.33)+.097*grit;
		tint*=1.-near*.52*seam(p.y*.672,.033,aa*.42);
		metal=.27;
		rough=.211;
	}else if(k==16||k==3){
		hot=k==16?.449+night*1.873:1.43;
	}else{
		tint*=.854+.206*grit;
	}
	float damp=wet&&!interior?.87:.0;
	rough=mix(rough,max(.16,rough*.53),damp);
	float shade=interior?.61+.39*smoothstep(.0,.41,local.y):1.;
	ALBEDO=tint*shade;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=.33+metal*.36;
	EMISSION=reflected+tint*(hot+(interior?.187:night*.061))*shade+art_color(vec3(.34,.497,.642))*metal*(.107+.432*rim);
}
