shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/object_values.gdshaderinc"

// Slot zero is reserved for steel_age on the rim of the same wheel.
OBJECT_VALUE vec2 tread_state OBJECT_SLOT(2) = vec2(0.);
OBJECT_VALUE vec2 contact_load OBJECT_SLOT(1) = vec2(0.);
varying float rubber_ao;

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D tire_cast : filter_linear_mipmap_anisotropic, repeat_disable;
#endif
uniform sampler2D finish_map : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D rubber_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D touring : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool imported = false;
uniform bool wet = false;
varying vec3 tire_normal;
varying vec3 local_at;

float tread_channel(float coordinate, float width) {
	float pixel = max(fwidth(coordinate), 0.005);
	return (1.0 - smoothstep(width, width + pixel, abs(fract(coordinate + 0.5) - 0.5)))
		* (1.0 - smoothstep(0.15, 0.55, pixel));
}

void vertex() {
	tire_normal = NORMAL;
	local_at = VERTEX;
	rubber_ao = 1.;
	// Rotate world up back into the rolling wheel plane. The estate has
	// its axle along local Y and the other wheels have nonuniform scale.
	// Ignore the rim, keep the original mould coordinates for lettering.
	mat3 wheel = mat3(MODEL_MATRIX);
	vec2 radial = imported ? VERTEX.yz : VERTEX.xz;
	float ratio = length(radial) / (imported ? .311 : .38);
	vec2 vertical = vec2(imported ? wheel[1].y : wheel[0].y, wheel[2].y);
	float scale_r = length(wheel[2]);
	float clearance = (imported ? .332/1.065*scale_r : .37) + .010;
	float h = dot(radial,vertical) + clearance;
	if (contact_load.x > -1.5 && h < .168 && ratio > .68 && ratio < 1.04) {
		vec2 up = vertical / max(.001, length(vertical));
		float pressure = clamp(contact_load.x,-1.,1.);
		float footprint = .011 + pressure*.007;
		float shoulder = smoothstep(.68,.923,ratio);
		float near_ground = 1.-smoothstep(.022,.168,h);
		float stretch = near_ground*shoulder*(footprint + (imported ? .0115 : .0));
		// Ease the casing into the road with a rounded transition to
		// the footprint. The shoulder flexes out as pressure increases.
		float fillet = max(.0,.006-abs(stretch-h));
		float down = min(stretch,h)-fillet*fillet/.024;
		float face = imported ? VERTEX.x : -VERTEX.y;
		float scale_x = length(imported ? wheel[0] : wheel[1]);
		float bulge = smoothstep(.70,.85,ratio)*(1.-smoothstep(.89,1.,ratio));
		float flex = sign(face)*bulge*(.006+.004*pressure)*smoothstep(.035,.077,abs(face));
		float shear = contact_load.y*(.0028+.001*pressure)*shoulder;
		float shift = (flex+shear)*near_ground/scale_x;
		vec2 rise = -up*(down/scale_r);
		VERTEX += imported ? vec3(shift,rise) : vec3(rise.x,-shift,rise.y);
		rubber_ao = mix(.38,1.,smoothstep(.0,.064,h-down));
	}
}

void fragment() {
	// The sedan wheels are baked into car space, with X along the axle.
	float sidewall = smoothstep(0.48, 0.86, abs(imported ? tire_normal.x : tire_normal.y));
	float lateral = imported ? UV.y : local_at.y;
	float rotation = UV.x;
	float groove = 1.0 - smoothstep(0.035, 0.12, abs(fract(lateral * 18.0) - 0.5));
	float tread = 1.0 - smoothstep(0.035, 0.15, abs(fract(rotation * 56.0 + abs(lateral) * 7.0) - 0.5));
	float radius = imported ? length(local_at.yz) : length(local_at.xz);
	vec2 radial = imported ? local_at.yz : local_at.xz;
	float rim_angle = atan(radial.x,radial.y+0.00001);
	// The sedan tire vertices are measured before the 1.065 wheel scale.
	float shoulder = radius/(imported ? 0.311 : 0.38);
	float resolving = 1.0-smoothstep(0.013,0.045,fwidth(shoulder));
	float sector = abs(cos(rim_angle*3.0));
	float border = abs(shoulder-(imported ? 0.788 : 0.777));
	float shoulder_band = (1.0-smoothstep(0.042,0.059,border))*sidewall;
	float bars = tread_channel(121.0*rim_angle/TAU+shoulder*2.7,0.22);
	float molded = (0.28+0.66*bars)*smoothstep(0.42,0.49,sector)*shoulder_band*resolving;
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// The two tyres on an axle have opposite outward faces. Use their
	// wheel coordinates for a continuous, correctly handed radial mould.
	vec2 turn=imported?vec2(-sign(tire_normal.x)*radial.y,-radial.x)
		:vec2(sign(tire_normal.y)*radial.x,radial.y);
	vec2 cast_uv=vec2(.5)+turn/(imported?.622:.76);
	vec3 press=texture(tire_cast,cast_uv).rgb;
	float mark=sidewall*resolving;
	float raised_type=(press.b-.0714)*mark;
	molded*=1.-mark;
#endif
	float stripes = tread_channel(radius*36.0,0.025);
	float channels = max(groove, tread) * (1.0 - sidewall);
	float molded_ribs = 0.0;
	if (imported) {
		float across = abs(local_at.x);
		float spin = atan(local_at.y,local_at.z + 0.00001) / TAU;
		channels = max(tread_channel(across*23.0+0.5,0.094),tread_channel(spin*48.0+across*7.0,0.094))*(1.0-sidewall);
		float raised = min(abs(radius-0.238),abs(radius-0.283));
		molded_ribs = (1.0-smoothstep(0.002,0.005+fwidth(radius),raised))*sidewall;
	} else {
		float lane = lateral / 0.33;
		float across = abs(lane);
		float rain_grooves = tread_channel(lane * 4.8 + 0.5, 0.073);
		float edge = smoothstep(0.24, 0.43, across);
		float chevrons = tread_channel(rotation * 48.0 + across * 1.95 + edge * 0.28, 0.083);
		float sipes = tread_channel(rotation * 48.0 + across * 2.35 + 0.48, 0.026);
		channels = max(rain_grooves, max(chevrons, sipes * 0.34)) * (1.0 - sidewall);
		float rib_distance = min(abs(radius - 0.247), abs(radius - 0.346));
		molded_ribs = (1.0 - smoothstep(0.002, 0.006 + fwidth(radius), rib_distance)) * sidewall;
		stripes = 0.0;
	}
	float grit = mix(.5,fract(sin(dot(floor(local_at * 140.0), vec3(12.7, 73.1, 23.9))) * 43758.5453),resolving);
	float road_dust = (1.0 - sidewall) * (1.0 - channels) * (0.08 + grit * 0.14);
	vec3 rubber = imported ? texture(rubber_color, UV).rgb : vec3(0.027, 0.029, 0.032);
	float damp=max(float(wet),tread_state.y);
	float moisture = damp * mix(0.82, 0.32, sidewall);
	// Rubber bloom and road film wrap across the sidewall and tread.
	vec2 sample_at = radial + vec2(imported ? local_at.x : local_at.y,0.0);
	float powder = texture(finish_map,sample_at*0.61).r;
	float pitting = texture(finish_map,sample_at*4.37).r;
	float bloom = smoothstep(0.59,0.84,shoulder)*sidewall*(0.29+powder*0.69);
	vec3 charcoal = art_color(vec3(0.091,0.098,0.115))*(0.68+0.48*powder);
	vec3 dusty_rubber = mix(max(rubber,charcoal) * (1.0 - channels * 0.34 + stripes * sidewall * 0.11), vec3(0.065, 0.058, 0.05), road_dust * (1.0 - moisture));
	dusty_rubber *= 1.0 + molded_ribs * 0.62;
	dusty_rubber += art_color(vec3(0.087,0.085,0.082))*molded;
	float worn = smoothstep(0.78,0.92,shoulder)*(1.0-smoothstep(0.92,1.0,shoulder));
	dusty_rubber += art_color(vec3(0.087,0.075,0.062))*worn*(0.47+grit*0.53)*(1.0-moisture);
	// Embossed concentric bead and small traction marks. Fade them at
	// distance before the grooves are narrow enough to cause shimmering.
	float bead = abs(shoulder-0.904);
	float ridge = (1.0-smoothstep(0.002,0.012,bead))*sidewall*resolving;
	float dash = tread_channel(rim_angle*50.0/TAU+0.56*shoulder,0.27);
	float markings = (1.0-smoothstep(0.008,0.014,abs(shoulder-0.865)))*dash*sidewall*resolving;
	float grazing = pow(1.0-clamp(dot(VIEW,NORMAL),0.0,1.0),2.0);
	dusty_rubber += art_color(vec3(0.093,0.091,0.087))*(ridge+markings*0.74);
	dusty_rubber *= 1.0+0.63*grazing+0.17*(grit-0.5)*resolving;
	dusty_rubber += art_color(vec3(0.091,0.084,0.070))*bloom*(1.0-moisture);
	// Rubber bloom follows the wheel rotation. Give the shoulder a thin
	// polished band and let the water pick up the raised tread blocks.
	vec2 uv = vec2(rim_angle*6./TAU,shoulder*2.5+lateral*2.);
	vec3 grain = texture(touring,uv).rgb;
	float rub = (grain.g-.5)*worn;
	dusty_rubber *= .89+.22*pitting+(.13*(grain.r-.5)+.28*rub)*resolving;
	dusty_rubber += vec3(.009,.007,.005)*grain.b*resolving*(1.-moisture);
	moisture = clamp(moisture+.17*max(.0,rub)+.13*damp*(1.-channels),0.,1.);
	// Dry powder collects in the channels and around the shoulder.
	// Speckle is filtered in mould space and turns with the carcass.
	float clay=smoothstep(.23,.81,.57*powder+.43*pitting);
	float deposit=tread_state.x*clamp(.052+.16*channels+.32*clay+.145*worn,.0,.65);
	dusty_rubber=mix(dusty_rubber,art_color(vec3(.429,.365,.289))*(1.-.61*damp),deposit);
	ALBEDO = dusty_rubber * (1.0 - moisture * 0.22);
	// Shoulder embossing and siping share the turning tyre's rest space.
	float h=(.0014*ridge+.00063*markings-.0021*channels+.00032*grain.g)*resolving;
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	h+=.00112*raised_type;
	ALBEDO+=art_color(vec3(.129,.13,.141))*(.76*raised_type+mark*.39*length(press.rg-.5));
#endif
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
	float det=dot(dx,u);
	NORMAL=normalize(NORMAL-(dFdx(h)*u+dFdy(h)*v)*sign(det)/max(1.e-8,abs(det)));
	ALBEDO*=rubber_ao*(1.-channels*.25);
	ROUGHNESS = mix(0.78 + channels * 0.16 + road_dust * 0.16 - molded*0.2-ridge*0.21, 0.37, moisture) + 0.14*(pitting-0.53);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	ROUGHNESS=clamp(ROUGHNESS-.172*raised_type,.224,.99);
#endif
}
