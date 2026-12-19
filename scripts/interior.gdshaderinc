// Window-local ray casting. XY is a fraction of one bay, Y points up
// and Z runs from the glass toward the rear wall. All geometry here is
// analytical, so the existing city reflection and masonry samplers fit GL.
float interior_rect(vec2 p, vec2 extent, float aa) {
	vec2 d = abs(p)-extent;
	return 1.0-smoothstep(-aa,aa,max(d.x,d.y));
}

// Return the point on the first side, floor, ceiling or back wall hit
// by a viewing ray in a unit room. The fourth component identifies the
// surface (0 back, 1 side, 2 ceiling, 3 floor).
vec4 room_hit(vec2 start, vec2 ray) {
	vec2 plane = step(vec2(0.0),ray);
	vec2 hit = abs(plane-start)/max(vec2(0.0001),abs(ray));
	float depth = min(1.0,min(hit.x,hit.y));
	float face_id = hit.x<hit.y ? 1.0 : (ray.y>0.0 ? 2.0 : 3.0);
	return vec4(start+ray*depth,depth,depth<1.0?face_id:0.0);
}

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
		float trim = 1.0-smoothstep(0.046,0.066+aa,hit.y);
		room *= 1.0-trim*0.64;
		if (decor<0.61 && hit.w==0.0) {
			// A bay of books, boxes and wood shelving. Vary shelf gaps,
			// binding colours and headroom by room rather than by pixel.
			vec2 shelf = wall_uv*vec2(14.0,5.0);
			vec2 item = fract(shelf);
			float book = room_lottery(floor(shelf)+tenant*12.0);
			float height = 0.55+book*0.41;
			float spine = interior_rect(item-vec2(0.5,height*0.5),vec2(0.45,height*0.5),aa*4.0);
			spine *= step(0.15,book);
			vec3 cover = mix(vec3(0.18,0.34,0.31),vec3(0.69,0.29,0.16),book);
			cover += vec3(0.31)*step(abs(item.y-0.24),0.035);
			vec3 stock = mix(vec3(0.14,0.1,0.08),cover,spine);
			stock = mix(stock,vec3(0.41,0.30,0.2),step(0.913,item.y));
			float bookcase = interior_rect(wall_uv-vec2(0.39,0.41),vec2(0.296,0.396),aa);
			room = mix(room,stock,bookcase);
		} else {
			vec2 framed = wall_uv-vec2(0.38+0.19*level,0.56);
			float panel = interior_rect(framed,vec2(0.211,0.138),aa);
			float canvas = interior_rect(framed,vec2(0.191,0.118),aa);
			// Keep this separate from the vec4 horizon uniform in the tower shader.
			float painted_sky = smoothstep(-0.031,0.004,framed.y+0.036*sin(framed.x*14.0));
			room = mix(room,vec3(0.13,0.081,0.052),panel);
			room = mix(room,mix(vec3(0.28,0.39,0.36),vec3(0.86,0.63,0.38),painted_sky),canvas);
		}
		if (hit.w==1.0) { room *= 0.71; }
	}
	// Freestanding furniture. Test its depth before drawing so nothing
	// slides up the side walls as the player's viewing angle changes.
	vec2 front = start+ray*0.34;
	float inside = smoothstep(0.33,0.36,depth);
	float table_x = mix(0.41,0.61,decor);
	float board = interior_rect(front-vec2(table_x,0.305),vec2(0.33,0.016),aa);
	float legs = interior_rect(vec2(abs(front.x-table_x)-0.274,front.y-0.15),vec2(0.014,0.15),aa);
	room *= 1.0-inside*0.83*max(board,legs);
	vec2 prop = front-vec2(table_x+0.14*tenant-0.08,0.46);
	float stand = interior_rect(prop+vec2(0.0,0.07),vec2(0.011,0.07),aa);
	room *= 1.0-stand*inside*0.81;
	if (office || decor<0.26) {
		float bezel = interior_rect(prop,vec2(0.14,0.069),aa);
		float lcd = interior_rect(prop,vec2(0.13,0.059),aa);
		float screen = 0.41+0.24*step(0.52,fract(prop.y*49.0))*step(abs(prop.x),0.086);
		vec3 display = mix(vec3(0.07),vec3(0.25,0.58,0.87)*screen,lcd*lights_on);
		room = mix(room,display,bezel*inside);
	} else {
		float shade = interior_rect(vec2(prop.x,prop.y)*vec2(1.0+2.4*prop.y,1.0),vec2(0.079,0.053),aa);
		fixture += inside*shade;
		room += inside*light*0.57*exp(-8.2*length(prop));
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
