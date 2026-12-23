shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/block_light.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
global uniform vec4 gas_sun;
global uniform vec4 gas_front;
uniform sampler2D polishing:repeat_enable,filter_linear_mipmap_anisotropic;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D solar_film : filter_linear_mipmap,repeat_disable;
uniform sampler2D rolled_gold : filter_linear_mipmap_anisotropic,repeat_enable;
#endif
varying vec3 local;

vec3 droplets(vec2 p,float rain,float pixel){
	// A sparse field of convex beads attached to the glass in lens space.
	vec2 id=floor(p);
	vec3 seed=fract(vec3(id.x,id.y,id.x)*vec3(.1473,.1671,.2179));
	seed+=dot(seed,seed.zxy+17.4);
	seed=fract((seed.xxy+seed.yzx)*seed.zxy);
	vec2 xy=fract(p)-(.18+.64*seed.xy);
	xy.y*=.76+.22*seed.x;
	float radius=(.051+.158*seed.y*seed.y)*smoothstep(seed.z*.921,seed.z*.921+.21,rain);
	float fill=(1.-smoothstep(radius-pixel,radius+pixel,length(xy)))*smoothstep(.013,.057,radius);
	vec2 tilt=xy/max(radius,.001);
	return vec3(tilt*fill,fill);
}

void vertex() {
	local=VERTEX;
}

void fragment() {
	vec3 point=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 n=normalize(NORMAL);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	float day=clamp(gas_sun.w,.0,1.);
	float rain=clamp(gas_front.y,.0,1.);
	float power=city_supply(point);
	bool glass=abs(UV.x-5.)<.4;
	vec2 p=vec2((abs(local.x)-.034)/.028,(local.y-.104)/.024);
	float edge=pow(1.-clamp(abs(dot(n,VIEW)),.0,1.),2.);
	// The optical insert is a little more convex than the metal lip.
	vec3 lens=mat3(MODEL_MATRIX)*vec3(sign(local.x)*p.x*.117,p.y*.37+.126,.0);
	vec3 reflected=normalize(ray+float(glass)*lens);
	float pixel=max(length(dFdx(reflected)),length(dFdy(reflected)));
	float clear=1.-smoothstep(.024,.084,pixel);
	vec2 uv=local.xy*vec2(218.,239.);
	float width=clamp(max(fwidth(uv.x),fwidth(uv.y))*.63,.018,.24);
	vec3 drops=droplets(uv,rain,width)+droplets(uv*2.421+.83,rain*.66,width*1.87)*.57;
	// Filter out beads too small to resolve. Their normals would
	// otherwise sample isolated light sources on the night skyline.
	drops*=clear*float(glass)*(1.-smoothstep(.054,.176,width));
	vec3 offset=mat3(MODEL_MATRIX)*vec3(drops.xy*.168,.0);
	vec3 view=reflected_block(normalize(reflected+offset),pixel,glass?.003:.037,day);
	vec3 lines=texture(polishing,local.xy*12.2+local.z*4.23).rgb;
	float lamp=pow(max(.0,dot(reflected,gas_sun.xyz)),244.);
	float strip=pow(max(.0,1.-abs(.347-reflected.y)),15.);
	vec3 warm=vec3(1.,.664,.334);
	view*=mix(.37,1.,power)*vec3(1.-.19*rain,1.-.13*rain,1.);
	view+=warm*lamp*day*1.31;
	if(glass){
		float top=smoothstep(-.641,.847,p.y);
		float lower=smoothstep(-.977,-.142,p.y);
		vec3 film=mix(vec3(.842,.661,.561),vec3(.652,.778,.906),top);
		float flare=smoothstep(.0,.6,max(view.r,max(view.g,view.b)));
		// Smoked aviators keep a dark lower lens and a bright horizon.
		float smoke=.016+.048*top+.098*edge+.097*flare;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		// Hold the gradient on the actual lenses through head turns.
		// The lower lens reflects the cheek and the upper edge the sky.
		vec3 coat=texture(solar_film,.5+vec2(.45,-.46)*p).rgb;
		film=mix(vec3(.979,.749,.592),vec3(.707,.764,.815),coat.r);
		film+=vec3(-.048,.012,.095)*(coat.g-.51);
		smoke*=1.-.236*coat.b-.147*coat.r;
#endif
		vec3 glare=view*smoke*film;
		float bead=1.-smoothstep(.0,.317+width,length(drops.xy-vec2(-.32,.41)));
		glare+=vec3(.907,.991,1.)*bead*clamp(drops.z,.0,1.)*.167;
		glare+=vec3(.085,.104,.142)*lines.g*clear*(.22+lamp);
		// A second weak glint on the back face of the laminate.
		float caustic=1.-smoothstep(.0,.034,abs(p.y+.873-.21*p.x*p.x+.12*p.x));
		ALBEDO=art_color(vec3(.036,.027,.053));
		ROUGHNESS=.138;
		SPECULAR=.052;
		EMISSION=glare*(.288+.712*lower)+vec3(.0048,.0027,.0053)+warm*caustic*.015;
	}else{
		vec3 tint=art_color(COLOR.rgb);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec2 wire=vec2(local.x+.87*local.z,local.y-.14*local.z);
		vec3 plate=texture(rolled_gold,wire*38.).rgb;
		lines=mix(lines,plate,.66);
		tint*=1.+vec3(.173,.234,.324)*(plate.b-.5);
#endif
		ALBEDO=tint*(.53+.28*lines.b-.23*lines.g);
		METALLIC=.73;
		SPECULAR=.67;
		ROUGHNESS=.116+.133*lines.g+.087*lines.r;
		EMISSION=tint*(vec3(.131,.092,.052)+view*.816+warm*(.813*strip+.091*edge));
	}
}
