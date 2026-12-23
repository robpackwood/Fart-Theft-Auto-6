shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/skin_field.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/fibres.gdshaderinc"
uniform sampler2D hands_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool sports_jacket = false;
OBJECT_VALUE vec4 complexion : source_color = vec4(0.84,0.623,0.518,1);
OBJECT_VALUE vec4 garment_tint : source_color = vec4(0.412,0.18,0.526,1);
OBJECT_VALUE vec2 controls = vec2(0);
varying vec3 rest;

void vertex() {
	rest = VERTEX;
	// Follow the wheel, with a softer response toward the elbows.
	vec3 hub = vec3(0.0084,-0.1045,-0.2824);
	vec3 axis = normalize(vec3(0,-.105,.089));
	float grip = (1.0-smoothstep(-0.208,-0.059,VERTEX.z))*smoothstep(-0.338,-0.188,VERTEX.y);
	// Zero-weight leather is the belt over the separate, stationary tee.
	// The watch and other leather pieces must still follow the wheel.
	bool belt = UV.x==12. && UV.y==0.;
	// The knuckles and fingers travel as one rigid grip, including the
	// fingertips at the top of the rim. Ease the twist down the forearm.
	if(UV.x==15.) grip=max(grip,1.-smoothstep(-.116,-.061,VERTEX.z));
	float a = belt ? 0.0 : controls.x*grip;
	vec3 offset = VERTEX-hub;
	float c = cos(a);
	float s = sin(a);
	VERTEX = hub+offset*c+cross(axis,offset)*s+axis*dot(axis,offset)*(1.0-c);
	// In the rim plane the two radii are 150 and 137.64 mm. Correct
	// the circular path so the hands stay on the tilted ellipse.
	vec3 up_rim=vec3(0.,axis.z,-axis.y);
	float minor=length(vec2(.105,.089));
	VERTEX+=(minor/.150-1.)*offset.x*s*up_rim;
	VERTEX.x-=(.150/minor-1.)*dot(offset,up_rim)*s;
	NORMAL = NORMAL*c+cross(axis,NORMAL)*s+axis*dot(axis,NORMAL)*(1.0-c);
	if(!belt) VERTEX.z += controls.y*smoothstep(-0.30,-0.091,rest.y)*(1.0-grip);
}

void fragment() {
	int part = int(UV.x+0.5);
	vec3 base = art_color(COLOR.rgb);
	float rough = 0.62;
	float foil = 0.0;
	if (part==1 || part==2 || part==11) {
		float relief = dress_surface(rest,VERTEX,NORMAL,false,part!=11);
		if (part!=11) { base = garment_tint.rgb; }
		if (part==1 && sports_jacket) {
			float seam = abs(abs(UV2.y)-0.251);
			float width = clamp(0.5*fwidth(UV2.y),0.001,0.32);
			float stripes = 1.0-smoothstep(0.104-width,0.104+width,seam);
			base = mix(base,art_color(vec3(0.92,0.878,0.75)),stripes);
		}
		if (part==2 && rest.z<0.0) {
			float fold = abs(rest.x);
			float opening = smoothstep(-0.006,0.003,rest.y+0.151-fold*1.34);
			base = mix(base,art_color(vec3(0.87,0.839,0.73)),opening);
			float teeth = (1.0-smoothstep(0.003,0.005,fold))*(1.0-smoothstep(-0.175,-0.152,rest.y));
			base = mix(base,art_color(vec3(0.82,0.75,0.61)),teeth);
		}
		float wrinkle = 1.0+0.063*sin(rest.y*92.0+sin(rest.z*24.0+rest.x*16.0)*3.0);
		vec2 bolt=vec2(rest.x+.47*rest.z,rest.y-.33*abs(rest.x));
		vec3 pleats=texture(rumple,bolt*vec2(1.88,2.29)).rgb;
		base *= wrinkle*(.98+relief+.317*(pleats.r-.513)+.075*(pleats.b-.499));
		rough = 0.76;
	} else if (part==15) {
		vec3 palm=texture(hands_map,UV2).rgb;
		vec3 skin=skin_field(rest,.37);
		float grain=skin.b;
		NORMAL=apply_skin_relief(VERTEX,NORMAL,grain);
		vec3 tint=palm/max(art_color(vec3(.851,.624,.517)),vec3(.018));
		vec3 pressure=mix(vec3(1.),clamp(tint,vec3(.54),vec3(1.28)),.721*COLOR.a);
		base=complexion.rgb*skin_tint(skin,.98)*pressure*mix(.98,.167+.843*UV.y+.112*grain,COLOR.a);
		rough=.622-.084*UV.y;
	} else if (part==13) {
		vec3 skin=skin_field(rest,.37);
		base*=complexion.rgb*skin_tint(skin,1.);
		NORMAL=apply_skin_relief(VERTEX,NORMAL,skin.b);
		rough = 0.53;
	} else if (part==4) {
		foil = 0.65;
		rough = 0.24;
	} else if (part==14 || part==7) {
		float rib = 46.0*atan(UV2.y,UV2.x+0.00001);
		base *= 0.98+cos(rib)*0.17*(1.0-smoothstep(1.0,3.0,fwidth(rib)));
	} else if (part==12) {
		float tape = abs(UV2.x);
		float stitch = (1.0-smoothstep(0.04,0.11,abs(tape-0.8)));
		base *= 0.94+stitch*0.82+textile(rest).x*0.66;
		rough = 0.47;
	}
	float light = smoothstep(-0.37,-0.064,rest.y);
	// The torso is in the footwell shadow. Arms reach up to the wheel.
	bool exposed = part==13 || part==15;
	ALBEDO = base*mix(exposed?.91:.48,1.,light);
	METALLIC = foil;
	ROUGHNESS = rough;
	EMISSION = base*(0.052+foil*0.18);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	if(exposed){
		float response;
		EMISSION+=skin_light(ALBEDO,NORMAL,VIEW,mat3(VIEW_MATRIX),clamp(gas_sun.w,.0,1.),response);
		ALBEDO*=response;
	}else EMISSION+=street_bounce(ALBEDO,NORMAL,VIEW,mat3(VIEW_MATRIX),0.,0.)*.68;
#endif
}
