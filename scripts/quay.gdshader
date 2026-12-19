shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"
uniform sampler2D stone : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool storm=false;
uniform bool afloat=false;
uniform vec3 breach=vec3(0.);
varying vec3 at;
varying vec3 axis;
varying vec4 dye;
void vertex(){
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if (breach.z>0. && MODEL_MATRIX[3].y>.01 && distance(MODEL_MATRIX[3].xz,breach.xy)<breach.z){
		at.y-=4.;
		VERTEX=(inverse(MODEL_MATRIX)*vec4(at,1.)).xyz;
	}
	if (afloat) {
		// Long, low swells roll the gunwales gently, well below the mooring slack.
		at.y+=(storm?1.43:1.)*(.026*sin(dot(at.xz,vec2(.63,.35))-TIME*1.6)+.019*cos(at.z*.65+TIME*1.22));
		VERTEX=(inverse(MODEL_MATRIX)*vec4(at,1.)).xyz;
	}
	axis=normalize(mat3(MODEL_MATRIX)*NORMAL);
	dye=INSTANCE_CUSTOM;
}
void fragment(){
	vec2 uv=abs(axis.y)>.6?at.xz:vec2(abs(axis.x)>.65?at.z:at.x,at.y);
	vec3 sample_color=texture(stone,uv*.33).rgb;
	vec3 slope=texture(relief,uv*.33).rgb;
	float grain=dot(sample_color,vec3(.23,.63,.14));
	float film=1.-smoothstep(-2.63,-1.5,at.y+.43*(grain-.4));
	vec3 c=art_color(dye.rgb);
	float shine=.0;
	float lamp=.0;
	if(dye.a<.2){
		// Offset courses of wet stone along the tidal wall.
		vec2 wall=uv*vec2(.83,2.15);
		wall.x+=.5*floor(wall.y);
		vec2 edge=.5-abs(fract(wall)-.5);
		float seam=1.-smoothstep(.003,.029,min(edge.x,edge.y*.45));
		float fade=1.-smoothstep(26.,126.,length(at-CAMERA_POSITION_WORLD));
		c*=.69+.87*grain+.15*room_lottery(floor(wall))-.34*seam*fade;
		c*=mix(vec3(1.),vec3(.32,.49,.37),film);
	}else if(dye.a<.7){
		c*=.86+.35*grain;
		shine=.48;
		// Sun-facing bevels and weathered enamel.
		c+=.058*max(axis.y,.0);
	}else{
		lamp=1.0-gas_sun.w;
	}
	ALBEDO=c*(storm?.76:1.);
	EMISSION=c*(.075+2.3*lamp);
	METALLIC=shine;
	ROUGHNESS=.83-.45*shine-(storm?.22:.0)-.21*film;
	NORMAL_MAP=slope;
	NORMAL_MAP_DEPTH=.47-.67*shine;
}
