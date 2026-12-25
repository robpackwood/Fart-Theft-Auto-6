shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/room_hit.gdshaderinc"
global uniform vec4 gas_sun;
global uniform vec4 gas_air;
varying vec3 p;
varying flat vec3 local_eye;
varying flat vec4 finish;
varying flat float supply;

void vertex() {
	p=VERTEX;
	local_eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	finish=INSTANCE_CUSTOM;
	supply=city_supply(MODEL_MATRIX[3].xyz);
	// The rope pair and unloaded hook share one pivot at the trolley.
	// Do not let a gust move the trolley, sheaves or rigid jib.
	if(UV2.x>7.5 && UV2.x<8.5){
		float fall=UV2.y>21.?45.84:29.18;
		float length_m=max(.0,fall-p.y);
		float arc=(.009+.013*gas_air.z)*sin(TIME*.84+finish.a*6.28);
		VERTEX.z+=arc*length_m;
		VERTEX.y+=.5*arc*arc*length_m;
	}
}

// Project a shallow cab behind each pane. Keep the seat and the panel
// on different planes, so they pass each other as the view swings round.
vec3 booth(vec3 eye,float night,float aa) {
	vec3 wall=vec3(1.,30.32,1.74);
	vec3 size=vec3(2.39,2.12,1.68);
	vec3 relative=(p-wall)/size;
	vec3 look=(p-eye)/size;
	bool side=abs(relative.z)>abs(relative.x);
	vec2 uv=(side?relative.xy:relative.zy)+.5;
	vec2 ray=(side?look.xy:look.zy)/max(.025,abs(side?look.z:look.x));
	vec4 hit=room_hit(uv,ray);
	float glow=interior_rect(hit.xz-vec2(.47,.55),vec2(.32,.13),aa)*step(.98,hit.y);
	float sill=smoothstep(.19,.24,hit.y);
	float mullion=interior_rect(hit.xy-.5,vec2(.042,.56),aa);
	vec3 room=mix(vec3(.078,.091,.135),vec3(.617,.734,.81),sill);
	room*=.47+.53*hit.z-.38*mullion;
	vec2 seat=uv+ray*.51;
	float back=interior_rect(seat-vec2(.36,.44),vec2(.127,.237),aa);
	back+=interior_rect(seat-vec2(.36,.726),vec2(.095,.054),aa);
	room=mix(room,vec3(.036,.052,.067),min(1.,back)*smoothstep(.46,.53,hit.z));
	vec2 dash=uv+ray*.208;
	float console=interior_rect(dash-vec2(.796,.265),vec2(.187,.141),aa);
	room=mix(room,vec3(.052,.061,.081),console*smoothstep(.19,.23,hit.z));
	room+=glow*.74;
	return room*(vec3(.125,.184,.251)+vec3(1.01,.581,.242)*night);
}

void fragment() {
	int part=int(UV2.x+.5);
	float dusk=1.-smoothstep(.035,.55,gas_sun.w);
	vec3 paint=COLOR.rgb;
	if(part==1)paint*=finish.rgb;
	float pixel=max(length(dFdx(p)),length(dFdy(p)));
	if(part==9){
		// Expanded metal with a folded rim at the top and bottom.
		float u=abs(p.x)>abs(p.z)?p.z:p.x;
		float hem=abs(mod(p.y,3.08)-.51);
		vec2 cell=abs(fract(vec2(u*10.,p.y*16.))-.5);
		float mesh=1.-smoothstep(.31,.47,cell.x+cell.y);
		float screen=mix(mesh,.27,smoothstep(.012,.073,pixel));
		paint*=1.-.57*screen*(1.-smoothstep(.43,.48,hem));
		paint*=.78+.136*smoothstep(.18,.29,hem);
	}
	vec3 base=art_color(paint);
	float metal=part==2?.47:(part==3?.0:.21);
	float rough=part==3?.87:.47;
	// Pools from the site lamps are local to the piers, deck and jib.
	// Vertex paint carries the static occlusion from the Blender bake.
	float pad=exp(-.13*pow(abs(p.y-5.6),2.))*.24;
	float crosshead=exp(-.085*pow(abs(p.y-29.6),2.));
	float span=smoothstep(2.,9.,p.x)*smoothstep(26.,30.,p.y);
	vec3 light=vec3(1.,.71,.45)*pad+vec3(.66,.82,1.)*(.52*crosshead+.21*span);
	vec3 lit=base*light*dusk;
	if(part==4){
		float fresnel=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
		base*=.36;
		lit=mix(booth(local_eye,dusk,clamp(pixel*.59,.006,.21)),vec3(.16,.25,.39),fresnel);
		metal=.47;
		rough=.19;
	}
	if(part==5)lit+=vec3(1.,.82,.54)*2.07*dusk;
	if(part==6){
		float pulse=smoothstep(.62,.97,cos(3.42*TIME+finish.a*6.28));
		lit+=vec3(1.,.054,.011)*(.41+1.24*dusk+2.4*pulse);
	}
	ALBEDO=base;
	METALLIC=metal;
	ROUGHNESS=rough;
	EMISSION=lit*supply;
}
