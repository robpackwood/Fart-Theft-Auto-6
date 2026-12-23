shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"
#include "res://scripts/island_rays.gdshaderinc"

uniform sampler2D frequency : repeat_disable, filter_linear_mipmap_anisotropic;
uniform float flight;
uniform bool wet;
uniform bool night;
varying vec3 local;
varying vec3 global_pos;
varying flat float finish;
varying float exposure;

void vertex() {
	finish=UV.x;
	exposure=UV.y;
	if (finish>7.5) {
		float side=sign(VERTEX.z);
		vec2 shaft=vec2(-3.31,1.739*side);
		float angle=6.2831853*fract(flight*(678./214.))*side;
		mat2 spin=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
		VERTEX.yz=shaft+spin*(VERTEX.yz-shaft);
		NORMAL.yz=spin*NORMAL.yz;
	}
	COLOR.rgb=art_color(COLOR.rgb);
	local=VERTEX;
	global_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	float footprint=max(length(dFdx(local)),length(dFdy(local)));
	float detail=1.-smoothstep(.013,.083,footprint);
	float damp=wet ? .96 : .0;
	vec3 paint=COLOR.rgb;
	float rough=.51;
	float metal=.0;
	vec3 glow=vec3(.0);
	if (finish<.5) {
		// Follow the circumference on either side. The flat print and all
		// stripes share the same derivative filtering through the LOD changes.
		float h=atan(local.y,max(.0001,abs(local.z)))*3.05;
		float x=local.x-.57;
		vec2 tape=vec2(.5+x*sign(local.z)*.125,.5-h*.25);
		float mask=texture(frequency,tape).r;
		float subtitle=1.-smoothstep(-.91,-.62,h);
		vec3 ink=mix(vec3(1.,.887,.672),vec3(.116,.873,.691),subtitle);
		float warm=smoothstep(-2.98,2.75,local.y);
		float edge=abs(x);
		float line=max(.006,footprint*.66);
		float ribbon=1.-smoothstep(3.434-line,3.434+line,edge);
		float cream=1.-smoothstep(3.762-line,3.762+line,edge);
		float trim=1.-smoothstep(.046,.046+line,abs(edge-3.932));
		vec3 red=mix(vec3(.316,.009,.027),vec3(.856,.078,.098),warm);
		vec3 ground=mix(red,vec3(.916,.651,.274),max(cream,trim*.84));
		ground=mix(ground,mix(vec3(.021,.019,.053),vec3(.062,.083,.178),warm),ribbon);
		float arc=atan(local.z,local.y+.00001)*3.81971863;
		float seams=1.-smoothstep(.003,.014+line,abs(fract(arc+.5)-.5));
		float joint=1.-smoothstep(.002,.011+line,abs(fract((x+.2)/1.29)-.5));
		float stitching=.5+.5*cos(arc*437.)*cos(x*182.);
		float ribs=.955+.045*cos(arc*6.28318+3.14159);
		float fiber=(stitching-.5)*(1.-smoothstep(.004,.014,footprint));
		float shape=ribs+fiber*.11-(.224*seams+.13*joint)*detail;
		paint=mix(ground,ink,mask)*shape;
		rough=.65-.22*damp-.047*mask+.17*fiber;
		float ambient=night?.215:.051;
		glow=paint*(ambient+mask*(night?1.18:.34));
	} else if (finish<2.5 || finish>7.5) {
		metal=finish<1.5 ? .17 : .68;
		rough=.416;
		paint=metal_finish(paint,vec2(local.x+local.z,-local.y),.273,metal,detail,rough);
		rough-=.128*damp;
	} else if (finish<3.5) {
		// A thin sky reflection over the warm, internally lit gondola.
		vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
		vec3 ray=normalize(global_pos-CAMERA_POSITION_WORLD);
		float rim=pow(max(.0,1.-abs(dot(n,ray))),2.);
		float height=clamp((local.y+3.454)*2.03,.0,1.);
		float scatter=.0;
		if (wet && detail>.01) {
			vec2 beads=vec2(local.x,local.y+flight*.096)*vec2(98.,63.);
			vec2 d=fract(beads)-.5;
			scatter=step(.74,room_lottery(floor(beads)))*(1.-smoothstep(.02,.188,length(d)));
			n=normalize(n+vec3(scatter*d*.86,.0));
		}
		vec3 r=reflect(ray,n);
		vec3 sky=art_color(mix(gas_horizon,gas_sky,smoothstep(-.14,.45,r.y)));
		if (gas_rt && length(global_pos-CAMERA_POSITION_WORLD)<68.) sky=trace_city(global_pos+n*.17,r,.11);
		float edge=abs(fract((local.x+.109)*1.373)-.5);
		float blind=smoothstep(.417,.449,edge);
		float sill=1.-smoothstep(.0,.127,height);
		float shade=mix(.54,1.,smoothstep(.0,.29,1.-height))*(1.-.43*blind-.42*sill);
		float strip=1.-smoothstep(.013,.038,abs(height-.766));
		paint=paint*(.31+.282*height)+.051*scatter;
		glow=sky*(.22+.42*rim)+vec3(.24)*scatter;
		glow+=(night?vec3(.691,.384,.162):vec3(.023,.051,.067))*(.31+.41*height+.441*strip)*shade;
		rough=.126;
		metal=.238;
	} else {
		float beacon=finish>4.5 && finish<5.5 ? pow(max(.0,cos(flight*6.2831853)),22.) : .0;
		glow=paint*((night?1.7:.58)+2.4*beacon);
		rough=.236;
	}
	AO=exposure;
	ALBEDO=paint*(.61+.39*exposure)*(1.-.084*damp);
	EMISSION=glow;
	ROUGHNESS=rough;
	METALLIC=metal;
}
