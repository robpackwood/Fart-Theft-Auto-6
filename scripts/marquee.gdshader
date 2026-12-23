shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
render_mode diffuse_burley;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"

uniform float drum;
uniform bool night;
uniform bool wet;
OBJECT_VALUE vec3 edging;
OBJECT_VALUE float badge_height;

varying flat float coating;
varying vec3 local;
varying vec3 world;
varying float exposure;

void vertex() {
	coating=UV.x;
	exposure=UV.y;
	if (coating>4.5) {
		mat2 spin=mat2(vec2(cos(drum),sin(drum)),vec2(-sin(drum),cos(drum)));
		vec2 hub=vec2(.0,badge_height);
		VERTEX.xy=hub+spin*(VERTEX.xy-hub);
		NORMAL.xy=spin*NORMAL.xy;
	}
	local=VERTEX;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment() {
	float footprint=max(length(dFdx(local)),length(dFdy(local)));
	float detail=1.-smoothstep(.006,.048,footprint);
	float water=wet?1.:.0;
	float power=city_supply(world);
	vec3 dye=COLOR.rgb;
	float rough=.39;
	float metal=.0;
	float gain=night?1.81:.39;
	vec3 lit=vec3(0.);
	vec2 p=local.xy-vec2(0.,badge_height);
	float d=length(p);
	vec3 trim=art_color(edging);
	if (coating<1.5) {
		metal=coating<.5?.166:.75;
		vec2 st=local.xy+local.z*vec2(.966,.442);
		dye=metal_finish(dye,st,.331,metal,detail,rough);
		if(local.z>.148){
			// Warm spill on the enamel follows both the bent glass
			// and the tubing around the circular cap.
			float seam=local.y<.224?length(vec2(max(abs(local.x)-.474,.0),local.y-.226))-.077:abs(local.x)-.551;
			float dist=p.y>-.704?abs(d-.688):abs(seam);
			float ring=exp(-dist*31.);
			lit=trim*gain*ring*.255;
		}
		rough-=water*.118;
	} else if(coating>3.5 && coating<4.5) {
		// Silvered washer door, with a curved window behind the bubbles.
		float rim=smoothstep(.13,.381,d);
		vec3 ray=normalize(VERTEX);
		float arc=smoothstep(.18,.34,p.y-.164*p.x+.13*ray.x);
		vec3 pane=mix(vec3(.004,.028,.051),vec3(.037,.377,.443),rim);
		dye=pane+arc*vec3(.22,.37,.42);
		lit=pane*gain*.67;
		rough=.105;
		metal=.195;
	} else {
		vec3 lamp=coating<2.5?trim:dye;
		float side=clamp(1.-abs(dot(normalize(VIEW),NORMAL)),.0,1.);
		lit=lamp*gain*(1.34-.43*side);
		dye=lamp*(.242+.452*power);
		rough=.153;
	}
	ALBEDO=dye*(.71+.29*exposure)*(1.-.097*water);
	EMISSION=lit*power;
	AO=exposure;
	METALLIC=metal;
	ROUGHNESS=clamp(rough,.06,.89);
}
