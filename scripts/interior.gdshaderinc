#include "res://scripts/room_hit.gdshaderinc"
#include "res://scripts/window_sets.gdshaderinc"

vec3 suite_interior(vec2 start, vec2 ray, float tenant, float level,
		vec3 light, bool office, float lights_on, float aa) {
	vec4 hit = room_hit(start,ray);
	float wall_x = hit.w==1.0 ? hit.z : hit.x;
	vec2 wall_uv = vec2(wall_x,hit.y);
	float depth = hit.z;
	float lateral = min(wall_x,1.0-wall_x);
	float corner = smoothstep(0.0,0.16,min(lateral,min(hit.y,1.0-hit.y)));
	float decor = fract(tenant*17.13+level);
	vec3 pigment = mix(vec3(0.42,0.51,0.51),vec3(0.78,0.63,0.43),decor);
	vec3 room = pigment*mix(0.48,0.88,corner);
	float fixture = 0.0;
	// Each address chooses two matching layers. Only the floor and
	// ceiling are analytic. Project returns onto the appropriate side.
	float choice=floor(fract(tenant*7.723+level*.57)*4.);
	float layer=(office?8.:0.)+2.*choice;
	float flip_x=step(.5,fract(tenant*13.92));
	if (hit.w==2.0) {
		// Suspended ceiling grid and fluorescent troffers in offices,
		// circular downlights and a plaster ceiling in apartments.
		vec2 tile = abs(fract(hit.xz*vec2(3.0,4.0))-0.5);
		float joint = smoothstep(0.472-aa,0.5,max(tile.x,tile.y));
		float panel = interior_rect(hit.xz-vec2(0.5,0.55),vec2(0.146,0.227),aa);
		float spot = length(fract(hit.xz*2.0)-0.5);
		fixture = office ? panel : 1.0-smoothstep(0.054,0.083+aa,spot);
		room = vec3(0.63,0.66,0.63)*(0.78-0.21*joint*(office?1.0:0.13));
		room *= 0.57+0.43*smoothstep(0.0,0.23,min(lateral,1.0-depth));
	} else if (hit.w==3.0) {
		vec2 floor_uv = hit.xz*vec2(11.0,3.0);
		floor_uv.y += 0.5*mod(floor(floor_uv.x),2.0);
		float board = room_lottery(floor(floor_uv));
		room = vec3(0.35,0.22,0.15)*(0.55+board*0.41);
	} else {
		vec2 pos=wall_uv;
		if(hit.w==1.)pos.x=mix(1.-depth,depth,step(.5,hit.x));
		vec3 backdrop=window_layer(layer,pos,aa,flip_x).rgb;
		float return_wall=step(.5,hit.w);
		room=mix(backdrop,pigment,.034+.28*return_wall);
		room*=mix(1.,.681,return_wall)*(.745+.255*corner);
	}
	// A clipped foreground plane has its own perspective and cannot
	// hang in midair outside a window or slide onto a side wall.
	float front_depth=mix(.29,.48,fract(tenant*2.97));
	vec2 front=start+ray*front_depth;
	float inside=smoothstep(front_depth,front_depth+.026,depth);
	if(inside>.0){
		vec4 object=window_layer(layer+1.,front,aa,flip_x);
		room=mix(room,object.rgb,inside*object.a);
	}
	float ambient = 0.52+0.46*smoothstep(0.0,0.29,depth);
	vec3 lit = mix(room*vec3(0.69,0.77,0.88),room*light*1.35,lights_on);
	return lit*ambient+light*fixture*(0.22+lights_on);
}

// Curtains hang just inside the window reveal. The slats, draw cords
// and fabric shift against the room when viewed from a passing vehicle.
vec3 window_shades(vec3 room, vec2 p, float tenant, float level, float aa,
		bool office, vec3 light, float lit, out float obscured) {
	float vertical = step(0.73,level);
	float material = fract(tenant*6.49+level*3.14);
	float lowered = mix(0.91,0.035,material)*step(0.17,tenant);
	float shade = smoothstep(1.0-lowered-aa,1.0-lowered+aa,p.y);
	float ready = 1.0-smoothstep(0.009,0.037,aa);
	vec3 tint = mix(vec3(0.83,0.76,0.66),vec3(0.44,0.53,0.57),level);
	if (office || material<0.43) {
		float blade = mix(p.y*24.0,p.x*16.0,vertical);
		float slat = smoothstep(0.05,0.93,fract(blade));
		float cut = smoothstep(0.15,0.35,fract(blade));
		float hem = 1.0-smoothstep(0.004,0.009+aa,abs(p.y-(1.0-lowered)));
		float cord = 1.0-smoothstep(0.002,0.006+aa,abs(abs(p.x-0.5)-0.33));
		tint *= 0.84+ready*(0.42*slat-0.22-0.27*cord-0.44*hem);
		shade *= 0.79+ready*(cut-0.75)*0.39;
	} else {
		float opening = 0.13+0.27*tenant+0.043*sin(p.y*4.7);
		shade = smoothstep(opening-aa,opening+aa,abs(p.x-0.5));
		tint = mix(vec3(0.34,0.46,0.5),vec3(0.73,0.37,0.24),level);
		tint *= 0.79+ready*0.25*cos(p.x*94.0+sin(3.5*p.y+tenant));
	}
	obscured = shade;
	return mix(room,tint*mix(vec3(0.61),light*0.87,lit),shade);
}
