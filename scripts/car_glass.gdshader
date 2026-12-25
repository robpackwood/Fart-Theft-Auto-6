shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/vehicle_reflection.gdshaderinc"
#include "res://scripts/bodywork.gdshaderinc"
#include "res://scripts/wiper_motion.gdshaderinc"

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D wiper_film : filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D finish_map : repeat_enable,filter_linear_mipmap_anisotropic;
uniform float wetness = 0.0;
OBJECT_VALUE bool rear_defroster = false;
OBJECT_VALUE bool sedan_rear_glass = false;
OBJECT_VALUE vec2 wiper_clearance = vec2(0.0);
OBJECT_VALUE float cabin_density = 0.0;
OBJECT_VALUE vec4 panel_state OBJECT_SLOT(6) = vec4(0.);
OBJECT_VALUE float window_travel OBJECT_SLOT(8) = 0.0;
varying vec3 pane;
varying vec3 local_normal;

void vertex() {
	pane = VERTEX;
	local_normal = NORMAL;
	VERTEX = crush(VERTEX,sedan_rear_glass);
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

// A point on the glass remembers the most recent outward or return
// pass analytically. Between wipes rain refills the edge first touched.
vec2 front_wash(vec3 p,float detail){
	int id=clamp(int(round(windscreen.x))-1,0,14);
	vec4 fit=sweep_fit[id];
	vec4 axis=sweep_tilt[id];
	vec2 at_pane=vec2(p.x,dot(p.yz-axis.xy,axis.zw));
	vec2 result=vec2(.0);
	float turn=arm_angle(windscreen.y,fit.w);
	for(int i=0;i<3;i++){
		if(i==2 && id!=6){break;}
		vec3 pivot=blade_polar(fit,i);
		vec2 q=at_pane-pivot.xy;
		float r=length(q)/pivot.z;
		float a=atan(q.y,q.x+1e-6);
		float travelled=clamp((a-PARKED)/(fit.w-PARKED),.0,1.);
		float stroke=acos(1.-2.*travelled)/TAU;
		float dt=windscreen.y-stroke;
		if(windscreen.y>=1.-stroke)dt=windscreen.y-(1.-stroke);
		if(dt<.0)dt=windscreen.z>.0?windscreen.z+windscreen.y-(1.-stroke):4.;
		float rim=smoothstep(.093,.12,r)*(1.-smoothstep(.978,1.006,r));
		float band=smoothstep(PARKED-.016,PARKED+.015,a)*(1.-smoothstep(fit.w-.021,fit.w+.019,a));
		float clearance=1.-smoothstep(.034,1.244-.39*windscreen.w,dt);
		float front=1.-smoothstep(.004,.016,abs(a-turn)*length(q));
		float line=1.-smoothstep(.001,.009,abs(r-.998));
		float water=(front*smoothstep(.04,.13,windscreen.y)*(1.-smoothstep(.92,1.,windscreen.y))+
			line*clearance*.53)*detail*step(.098,r)*step(r,1.013);
		result=max(result,vec2(rim*clearance,water)*band);
	}
	return result*smoothstep(.0,.119,windscreen.w);
}

// Integrate a fine resistive trace over this pixel. A fixed-width step
// shimmers from the chase camera as the glass pitches over bumps.
float heater_coverage(float cycles) {
	float footprint=max(fwidth(cycles),.001);
	float distance_to_row=abs(fract(cycles+.5)-.5);
	float area=clamp(.013+footprint*.5-distance_to_row,0.,min(footprint,.026));
	return (area/footprint)*(1.-smoothstep(.29,.79,footprint));
}

void fragment() {
	vec2 side_limits=panel_state.xy;
	float moisture=max(wetness,panel_state.w*.56);
	vec3 normal = normalize(NORMAL);
	float angle = max(0.0, 1.0 - abs(dot(normal, normalize(VIEW))));
	vec3 world_normal = mat3(INV_VIEW_MATRIX) * normal;
	float sheen = pow(angle, 2.5);
	float along = sedan_rear_glass ? pane.x * 0.94 : pane.z;
	float height = sedan_rear_glass ? pane.y * 0.94 : pane.y;
	float side = sedan_rear_glass ? step(0.77,abs(local_normal.z)) : step(0.71,abs(local_normal.x));
	bool coupe=sedan_rear_glass && chassis_ratio<0.95;
	float post_at=coupe ? 0.53*chassis_ratio : (sedan_rear_glass ? 0.12 : 0.32);
	float slide=side*(1.0-step(post_at,along));
	float cut=(sedan_rear_glass ? 1.33 : 1.46) - window_travel*(sedan_rear_glass ? 0.38 : 0.46);
	if(coupe) cut=mix(1.187,0.812,window_travel);
	if(side_limits.y>0.){
		cut=mix(side_limits.y,side_limits.x,window_travel);
	}
	if (slide > 0.5 && height > cut) {
		discard;
	}
	float remote = smoothstep(14.0,21.0,length(VERTEX));
	// Match the tint strip, laminate dots and window grime to this
	// body's actual header. A sedan-sized strip blacks out a tall SUV.
	float top = side_limits.y>0. ? side_limits.y-.101 : (sedan_rear_glass ? 1.316 : 1.425);
	float bottom = side_limits.y>0. ? side_limits.x : .94;
	float border = smoothstep(top-.118,top,height);
	float tint_alpha = 0.418 + side*(0.085+0.105*body_finish.x) + 0.27 * border + 0.29 * sheen + 0.11 * moisture;
	// The dashboard, pillars and roof shade the edges of the laminated pane.
	float lower_seal=1.-smoothstep(bottom+.015,bottom+.098,height);
	tint_alpha += lower_seal*.13 + .046*smoothstep(.24,.76,along);
	tint_alpha += 0.16*smoothstep(0.4,0.71,along);
	if (rear_defroster) {
		float post = min(abs(pane.z - 0.32), abs(pane.z - 0.91));
		tint_alpha = max(tint_alpha,side*(1.0-smoothstep(0.026,0.04,post)));
	}
	if (!sedan_rear_glass && !rear_defroster) {
		tint_alpha = 1.0;
	}
	ALPHA = clamp(mix(tint_alpha,1.0,remote)+0.50*cabin_density,0.0,1.0);
	vec3 bend = mat3(MODEL_MATRIX) * vec3(pane.x*0.12, (pane.y-1.22)*0.52, pane.z*0.23);
	vec3 curved = normalize(world_normal + bend);
	vec3 ray = reflect(mat3(INV_VIEW_MATRIX) * -normalize(VIEW), curved);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	NORMAL = normalize(mat3(VIEW_MATRIX) * mix(world_normal,curved,0.43 - 0.25 * angle));
#endif
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX,1.0)).xyz;
	vec3 reflected = avenue(ray,world,0.015);
	float tint = smoothstep(bottom,top+.10,height);
	float diagonal = pane.y - 0.105 * (pane.x + pane.z);
	float glint = smoothstep(1.18,1.20,diagonal) * (1.0 - smoothstep(1.20,1.36,diagonal));
	EMISSION = reflected * (0.22 + 0.32*tint + sheen*0.29) * (1.0 - cabin_density * 0.52);
	EMISSION += art_color(vec3(0.059,0.097,0.13)) * glint * (night ? 0.35 : 1.0);
	vec3 cells = pane * vec3(37.0, 26.0, 37.0)+body_finish.xyz;
	float seed = hash(floor(cells));
	float drops = smoothstep(0.52, 0.79, seed) * (1.0 - smoothstep(0.11, 0.30, length(fract(cells) - 0.5)));
	float detail = 1.0 - smoothstep(0.008, 0.028, max(length(dFdx(pane)), length(dFdy(pane))));
	float beads = drops * detail * smoothstep(seed * 0.46, seed * 0.46 + 0.32, moisture);
	float rear_trace = 0.0;
	float swept = 0.0;
	float windrow = 0.0;
	if(windscreen.w>.001 && along<-.19 && side<.5){
		vec2 cleared=front_wash(chassis_point(pane,sedan_rear_glass),detail);
		swept=cleared.x;
		windrow=cleared.y;
	}
	if (rear_defroster && along>.0) {
		float rear = smoothstep(0.55, 0.80, abs(world_normal.y)) * step(1.12, pane.z);
		vec2 from_pivot = vec2(pane.x + 0.13, (pane.y - 0.96) * 1.74);
		float radius = length(from_pivot);
		float bearing = atan(from_pivot.y, from_pivot.x + 0.0001);
		float arc = smoothstep(0.02, 0.09, bearing) * (1.0 - smoothstep(wiper_clearance.x - 0.04, wiper_clearance.x + 0.04, bearing));
		swept = rear * arc * smoothstep(0.11, 0.16, radius) * (1.0 - smoothstep(0.48, 0.52, radius)) * wiper_clearance.y;
		rear_trace = rear;
	}
	beads *= 1.0 - swept * 0.93;
	float runnels = 0.0;
	if (moisture > 0.0) {
		// Sparse channels stay attached to the glass while the water moves downward.
		float column = (pane.x + pane.z * 0.87) * 39.0;
		float channel = hash(vec3(floor(column), 21.0, 5.0));
		float wiggle = 0.10 * sin(pane.y * 24.0 + channel * 15.0);
		float across = abs(fract(column) - 0.5 + wiggle);
		float progress = fract(pane.y * 6.0 + TIME * mix(0.31, 0.64, channel) + channel);
		float trail = smoothstep(0.43, 0.76, progress) * (1.0 - smoothstep(0.80, 0.98, progress));
		runnels = smoothstep(0.68, 0.92, channel) * (1.0 - smoothstep(0.025, 0.14, across))
			* trail * detail * moisture * (1.0 - swept * 0.92);
	}
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Keep beads in glass coordinates, including the clean swept area.
	vec2 glaze_uv=vec2(pane.z+.73*pane.x,pane.y+.41*pane.x)*2.37;
	vec3 beads_map=texture(wiper_film,glaze_uv).rgb;
	float still_wet=detail*moisture*(1.-swept*.96);
	beads=clamp(.74*beads+still_wet*(.48*beads_map.r+.38*beads_map.g),.0,1.);
	runnels=clamp(runnels*(.43+1.16*beads_map.b),.0,1.);
#endif
	ALBEDO = mix(art_color(vec3(0.007, 0.011, 0.043)), art_color(vec3(0.014,0.064,0.145)),tint) + vec3(0.12, 0.17, 0.20) * beads;
	ALBEDO += vec3(0.10, 0.16, 0.20) * runnels * (0.64 + sheen * 0.36);
	ALBEDO += vec3(0.024, 0.034, 0.041) * moisture * rear_trace * (1.0 - swept);
	if (rear_defroster) {
		float inset = (1.0 - smoothstep(0.49, 0.55, abs(pane.x))) * smoothstep(1.01, 1.05, pane.y)
			* (1.0 - smoothstep(1.34, 1.37, pane.y));
		float line = heater_coverage(pane.y/.055)*rear_trace*inset;
		ALBEDO = mix(ALBEDO, vec3(.162,.067,.031), line*.82);
		float side_glass = smoothstep(0.57, 0.65, abs(pane.x))
			* smoothstep(-0.46, -0.38, pane.z) * (1.0 - smoothstep(1.04, 1.13, pane.z));
		float divider_distance = min(abs(pane.z - 0.32), abs(pane.z - 0.91));
		float divider = 1.0 - smoothstep(0.022, 0.034, divider_distance);
		float belt_seal = 1.0 - smoothstep(0.025, 0.041, pane.y - 0.91);
		float rubber_trim = max(divider, belt_seal) * side_glass;
		ALBEDO = mix(ALBEDO, vec3(0.021, 0.023, 0.025), rubber_trim);
	}
	if (sedan_rear_glass) {
		// The imported sedan points along local X and uses Z across the glass.
		float rear = smoothstep(0.68, 0.91, pane.x) * smoothstep(0.32, 0.66, world_normal.y);
		float width = 1.0 - smoothstep(0.54, 0.66, abs(pane.z));
		float heater = heater_coverage(pane.y/.048)*rear*width;
		float bus_bar = (1.0 - smoothstep(.002,.009,abs(abs(pane.z)-.57)))*rear*detail;
		ALBEDO = mix(ALBEDO,vec3(.162,.067,.031),max(heater*.82,bus_bar*.38));
	}
	// Ceramic frit and dot fade at the top edge of laminated glass.
	// Use rest coordinates so the laminate travels with an open window.
	float across_pane = sedan_rear_glass ? pane.z : pane.x;
	vec2 screen = vec2(mix(across_pane,along,side),height+slide*window_travel*(sedan_rear_glass ? 0.38 : 0.46));
	float rim_distance = top-screen.y;
	float hard_strip = 1.0-smoothstep(0.009,0.017,rim_distance);
	vec2 row = screen*vec2(94.0,108.0);
	float dots = length(fract(row)-0.5);
	float frit = (1.0-smoothstep(0.18,0.41,dots))*(1.0-smoothstep(0.016,0.064,rim_distance));
	float edge_dark = max(hard_strip,detail*frit)*(1.0-side);
	float stain = texture(finish_map,screen*vec2(0.94,0.14)+body_finish.xy).r;
	float grime = texture(finish_map,screen*2.1+body_finish.yx).r;
	float seal = 1.0-smoothstep(bottom,bottom+.108,height+0.031*(stain-0.46));
	float haze = (0.18+0.74*seal)*smoothstep(0.34,0.73,0.57*stain+0.43*grime);
	haze *= mix(0.24,0.91,body_finish.z);
	haze += panel_state.z*(.034+.38*seal+.127*smoothstep(.45,1.26,along))*grime;
	haze *= (1.-swept)*(1.0-0.68*moisture);
	vec3 lamination = mix(vec3(0.89,1.025,1.068),vec3(0.89,1.098,0.964),body_finish.y);
	float grazing=1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.);
	// Preserve the occupants through the front pane. At grazing angles
	// the two laminated surfaces mask the cabin with a tinted reflection.
	float grazing_film=grazing*grazing*grazing;
	float clarity=(1.-edge_dark)*(1.-haze)*(1.-.4*moisture);
	// Lightly laminated windscreen and moving side panes, smoked fixed
	// rear quarters. Keep the heater, roof frit and seal intact and blend
	// to the opaque distance model before its seats are retired.
	float front_pane=1.-smoothstep(post_at-.054,post_at+.036,along);
	float show_cabin=front_pane*(1.-remote)*(1.-cabin_density)*(1.-.74*border)*(1.-.58*lower_seal);
	float fresnel=pow(grazing,4.);
	float clarity_angle=show_cabin*(1.-smoothstep(.38,.92,grazing));
	float density=mix(.86,mix(.548,.617,side),clarity_angle);
	ALPHA*=mix(1.,mix(density,1.,grazing_film),clarity);
	EMISSION*=mix(1.,.79-.195*clarity_angle+.26*grazing_film+.129*fresnel,clarity);
	// Narrow polished edge at the exposed top of a lowered side window.
	float glass_edge=(1.-smoothstep(.001,.006,abs(height-cut)))*slide*detail*smoothstep(.014,.071,window_travel);
	EMISSION+=art_color(vec3(.68,.939,.92))*(.23+.42*gas_sun.w)*glass_edge;
	ALPHA=mix(mix(ALPHA,.87,glass_edge),1.,remote);
	EMISSION *= lamination*(1.0-0.78*edge_dark-0.15*haze);
	ALBEDO = mix(ALBEDO,art_color(vec3(0.044,0.065,0.079)),edge_dark);
	ALBEDO += art_color(vec3(0.28,0.28,0.24))*haze;
	ALPHA = mix(ALPHA,1.0,max(edge_dark,0.23*haze));
	ALPHA=clamp(ALPHA*(1.-.18*swept)+.133*windrow,.0,1.);
	EMISSION+=art_color(vec3(.231,.317,.433))*windrow;
	// The tinted reflection above already includes the solar disc.
	// Keep a softer glint from direct lighting on the outer laminate.
	ROUGHNESS = mix(.231,.205,moisture) + beads * 0.12 - runnels * 0.035 + 0.23*haze;
	SPECULAR = .162;
	METALLIC = .0;
	if (cabin_density > 0.0) {
		// Use model space so the moving color stays inside this car's windows.
		vec3 p = pane * 6.5;
		float pulse = TIME * 1.05;
		float billows = sin(p.x + p.z * 0.71 + pulse) * cos(p.y * 0.82 - pulse * 0.48);
		billows += 0.43 * sin(p.z * 1.95 - p.y * 1.2 + p.x * 0.54 - pulse * 0.77);
		float cloud = smoothstep(0.67 - cabin_density * 1.27, 1.24 - cabin_density * 0.67, billows);
		float opacity = smoothstep(0.03, 0.65, cabin_density) * (0.20 + cloud * 0.80) * (1.0 - sheen * 0.64);
		vec3 vapor = mix(vec3(0.20, 0.33, 0.029), vec3(0.56, 0.76, 0.13), cloud);
		ALBEDO = mix(ALBEDO, vapor, opacity * 0.86);
		EMISSION = mix(EMISSION, vapor * 0.16,opacity);
	}
	if (crush_a.w > 0.0) {
		vec3 p = chassis_point(pane,sedan_rear_glass);
		vec4 strike = nearest_hit(p);
		float side_hit = 1.0-step(1.95,abs(strike.z));
		float which = mix(sign(p.z*strike.z),sign(p.x*strike.x),side_hit);
		vec2 center = vec2(mix(strike.x*0.61,clamp(strike.z,-0.42,0.81),side_hit),side_limits.y>0.?mix(side_limits.x,side_limits.y,.39):(sedan_rear_glass ? 1.076 : 1.14));
		vec2 point = vec2(mix(p.x,p.z,side_hit),p.y);
		vec2 offset = (point-center)*vec2(1.0,mix(1.81,1.0,side_hit));
		float pane_mask = (1.0-abs(side_hit-side))*max(0.0,which);
		float pixel = length(fwidth(offset));
		float cracks = splinters(offset,strike.w,pixel)*pane_mask;
		float major = smoothstep(0.49,0.99,strike.w)*pane_mask;
		// Secondary impact point near the lower window seal and a field
		// of crazed safety glass. Windshields stay laminated, loose side
		// window fragments can detach at the centre of a serious strike.
		vec2 other = offset+vec2(0.39*sign(center.x+0.001),0.16);
		cracks = max(cracks,major*splinters(other*1.43,strike.w,pixel*1.43));
		vec2 pattern = (offset+vec2(0.065))*vec2(22.0,26.0);
		float detail_aa = 1.0-smoothstep(0.015,0.046,pixel);
		pattern += vec2(0.32*sin(pattern.y*1.9),0.38*cos(pattern.x*2.4));
		float shard = hash(vec3(floor(pattern),4.0));
		float irregular = length(offset)+0.032*shard+0.035*sin(offset.y*46.0)*sin(offset.x*32.0);
		float frost = major*(1.0-smoothstep(0.04,0.28,irregular));
		float missing = major*side_hit*(1.0-smoothstep(0.084,0.175,irregular));
		if (missing > 0.57 && shard < 0.97) { discard; }
		float fragmented = frost*(0.38+0.58*mix(0.5,shard,detail_aa));
		float broken = max(fragmented,cracks);
		ALPHA = mix(ALPHA,1.0,broken);
		ALBEDO = mix(ALBEDO,art_color(vec3(0.66,0.76,0.79)),broken);
		EMISSION = mix(EMISSION,vec3(0.28,0.36,0.41)*(night ? 0.37 : 1.0),broken);
		ROUGHNESS += broken*0.42;
	}
}
