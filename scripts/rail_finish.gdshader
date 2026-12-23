shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"

OBJECT_VALUE vec3 line_color=vec3(.02,.577,.553);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D steel_screen : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D brake_grit : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D transit_weave : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D rail_mill : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D concrete:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D texture_fleck:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fabric:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool wet=false;
// Cosine and sine of fan rotation, then wiper deflection. The simulation
// supplies both, so the mechanism stops when the player opens photo mode.
uniform vec4 motion=vec4(1.,0.,1.,0.);
uniform bool interior=false;
uniform bool tail=false;
varying vec3 world;
varying vec3 local;
varying vec3 face;
varying vec3 eye;
varying flat float detail;

void vertex(){
	local=VERTEX;
	detail=UV.x;
	if(detail==31.){
		vec2 axis=vec2(0.,sign(VERTEX.z)*.659);
		mat2 turn=mat2(motion.xy,vec2(-motion.y,motion.x));
		VERTEX.xz=axis+turn*(VERTEX.xz-axis);
		NORMAL.xz=turn*NORMAL.xz;
		detail=2.;
	}else if(detail==32.||detail==33.){
		if(wet&&!tail){
			float side=sign(VERTEX.x);
			vec2 hub=vec2(.956*side,.93);
			float t=-side*motion.w;
			mat2 sweep=mat2(vec2(motion.z,t),vec2(-t,motion.z));
			VERTEX.xy=hub+sweep*(VERTEX.xy-hub);
			NORMAL.xy=sweep*NORMAL.xy;
		}
		detail=detail==32.?14.:0.;
	}
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=NORMAL;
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
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec2 col_dx=dFdx(p),col_dy=dFdy(p);
#endif
	vec3 speck=texture(texture_fleck,p*.773).rgb;
	float grit=dot(speck,vec3(.333));
	vec3 cement=texture(concrete,p*.266).rgb;
	float aa=max(.00001,max(length(dFdx(p)),length(dFdy(p))));
	// Measure across the rib, so a shallow view along it retains the detail.
	float across=fwidth(p.y);
	float hazard_width=clamp(fwidth((p.y+.63*p.x)*3.11)*.5,.001,.25);
	float fine=1.-smoothstep(.013,.142,aa);
	float near=1.-smoothstep(.08,.34,aa);
	float rim=pow(1.-clamp(dot(n,v),0.,1.),3.);
	float night=1.-smoothstep(.05,.48,gas_sun.w);
	float rough=.64;
	float metal=.0;
	float hot=.0;
	vec3 reflected=vec3(0.);
	int k=int(round(detail));
	// Only the Blender parts use UV.y for baked ambient exposure.
	float exposure=UV.y>.0?mix(.28,1.,UV.y):1.;
	if(k==29||k==30){
		tint=art_color(line_color);
		k=k==29?24:20;
	}
	if(k==24||k==27){
		// Baked enamel, satin steel and shadow under the swaged ribs.
		float relief=1.-smoothstep(.014,.035,across);
		float ribs=sin(p.y*89.)*relief;
		float crease=mix(.176,seam(p.y*14.165,.088,max(.001,across*5.)),relief);
		float grain=sin(p.y*587.+3.*grit)*(1.-smoothstep(.002,.005,across));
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
		if(fine>.0)tint=metal_finish(tint,p*.674,mud*.5+.06,metal,fine,rough);
		tint*=1.-mud*.22*(.31+.93*grit);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec2 spray=vec2(.721,.587);
		vec3 dust=textureGrad(brake_grit,p*spray,col_dx*spray,col_dy*spray).rgb;
		float oxide=fine*(.19+.81*mud)*clamp(dust.x-.56*dust.y+.27*dust.z,.0,1.);
		tint=mix(tint,art_color(vec3(.284,.179,.136)),oxide*.428);
		rough+=.17*oxide;
#endif
		reflected=art_color(mix(gas_horizon,gas_sky,.6))*(.12+.47*rim);
	}else if(k==25){
		vec3 bow=normalize(NORMAL+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*vec3(local.x*.084,(local.y-1.48)*.061,0.));
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,bow);
		vec3 sky=art_color(mix(gas_horizon,gas_sky,smoothstep(-.1,.46,ray.y)));
		if(gas_rt&&length(eye)<89.)sky=mix(trace_city(world,ray,.045),sky,smoothstep(73.,89.,length(eye)));
		float screen=smoothstep(1.58,2.12,p.y);
		float daylight=.29+.24*screen;
		// Tint the top of the laminated windscreen. The inspection
		// band and fine ceramic border move with each recessed pane.
		vec2 edge=vec2(.557,.469)-abs(vec2(abs(p.x)-.653,p.y-1.483));
		float border=smoothstep(.006,.043,min(edge.x,edge.y));
		float film=1.-.34*smoothstep(1.757,1.946,p.y);
		float rain=0.;
		if(wet&&length(eye)<27.){
			vec2 bead=p*113.;
			rain=step(.81,room_lottery(floor(bead)))*(1.-smoothstep(.04,.243,length(fract(bead)-.5)));
			rain*=1.-smoothstep(.002,.009,aa);
		}
		reflected=(sky*(.124+.451*rim)+art_color(vec3(.12,.247,.327))*daylight)*film*border;
		reflected+=vec3(rain*.206);
		tint*=mix(.397,1.,border);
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
			tint*=.75+(1.-smoothstep(.004,.012,aa))*(dot_grid-.47)*.33;
		}else{
			reflected=art_color(vec3(.15,.102,.06))*dot_grid*(1.-smoothstep(.002,.008,aa));
		}
		rough=.26;
	}else if(k==2||k==13||k==14||k==19||k==23){
		rough=.313+grit*.193;
		metal=.54;
		float stripe=sin(719.*p.y+grit*5.7);
		tint*=.918+.149*grit+stripe*.043*(1.-smoothstep(.0015,.0043,across));
		if(fine>.0)tint=metal_finish(tint,p*.84,k==14?.56:.11,metal,fine,rough);
		if(k==13||k==19){
			float u=k==13?p.x:p.y;
			float crease=seam(u*7.97,.11,aa*3.);
			tint*=1.-fine*(crease*.29-.09*sin(u*50.1));
		}
		if(k==23)tint*=1.-.283*near*seam(p.y*7.12,.067,aa*4.);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 temper=textureGrad(rail_mill,p*1.23,col_dx*1.23,col_dy*1.23).rgb;
		tint*=1.+fine*((temper.g-.5)*.171-.168*temper.r);
		rough+=fine*(.19*temper.b+.073*temper.g);
#endif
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
		float phase=abs(fract((p.y+.63*p.x)*3.11-.25)-.5);
		float band=smoothstep(.25-hazard_width,.25+hazard_width,phase);
		tint=mix(tint,art_color(vec3(.109,.109,.135)),mix(.5,band,near));
	}else if(k==18){
		float hole=max(seam(p.x*27.,.079,aa*9.),seam(p.y*27.,.079,aa*9.));
		tint*=vec3(.413+grit*.64+hole*.303*fine);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 weave=textureGrad(steel_screen,p*4.25,col_dx*4.25,col_dy*4.25).rgb;
		float screen_focus=1.-smoothstep(.002,.021,aa);
		tint*=1.+screen_focus*((weave.z-.26)*.85+.43*(weave.g-.5));
		rough=mix(rough,.52-.146*weave.z,screen_focus);
#endif
	}else if(k==20||k==21){
		float grain=texture(fabric,p*2.13).r;
		if(k==20){
			// Two-colour yarn chevrons with a staggered row of gold ticks.
			vec2 q=(abs(n.y)>.7?local.zx:p)*vec2(21.29,29.83);
			float tooth=abs(fract(q.x*.5)-.5)*2.;
			float stripe=1.-smoothstep(.074,.091+aa*12.,abs(fract(q.y+tooth*.693)-.5));
			float stitch=step(.64,fract(q.x+floor(q.y)*.53))*step(.681,fract(q.y));
			tint=mix(tint,art_color(vec3(.067,.135,.249)),stripe*.713*fine);
			tint=mix(tint,art_color(vec3(.993,.759,.37)),stitch*.363*fine);
			tint*=.529+1.12*grain;
		}else{
			float flecks=texture(texture_fleck,p*2.61).g;
			tint*=.51+.886*grain+.55*flecks;
			tint+=smoothstep(.47,.728,flecks)*fine*.114;
			tint*=1.-.36*smoothstep(.37,1.12,abs(local.x));
		}
		rough=k==20?.684:.87;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 yarn=textureGrad(transit_weave,p*3.12,col_dx*3.12,col_dy*3.12).rgb;
		tint*=1.+fine*(.271*(yarn.r-.5)+.159*(yarn.g-.5));
		rough-=.172*yarn.b*fine;
#endif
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
	shade*=exposure;
	ALBEDO=tint*shade;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=.33+metal*.36;
	EMISSION=reflected*exposure+tint*(hot+(interior?.187:night*.061))*shade+art_color(vec3(.34,.497,.642))*metal*(.107+.432*rim);
}
