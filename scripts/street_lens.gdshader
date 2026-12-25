shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;

uniform sampler2D frame : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
#if CURRENT_RENDERER != RENDERER_FORWARD_PLUS
uniform sampler2D blockers : filter_linear, repeat_disable, hint_default_black;
global uniform vec4 gas_sun;
#endif
uniform float focus_distance = 0.0;
uniform float aperture = 0.0;
uniform float rush = 0.0;
uniform float evening = 0.0;
uniform float after_dark = 0.0;
uniform float rain = 0.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

// Convert reverse-Z into camera-space distance using each backend's clip
// interval. CLIP_SPACE_FAR is -1 on GL and zero on the Metal path.
float view_z(vec2 uv, mat4 inv) {
	float raw = textureLod(depth, uv, 0.0).r;
	float clip = mix(CLIP_SPACE_FAR, 1.0, raw);
	return 1.0 / max(inv[2].w * clip + inv[3].w, 0.0001);
}

#if CURRENT_RENDERER != RENDERER_FORWARD_PLUS
float horizon(vec2 uv, float z, float radius, mat4 inv) {
	float d = z - view_z(uv, inv);
	return d * inversesqrt(radius * radius + d * d) * (1.0 - smoothstep(0.16, 0.50, abs(d)));
}

// Short depth rays catch occlusion from moving doors, limbs and foliage,
// including geometry absent from the static downtown light-space map.
float local_shadow(vec3 eye, vec3 light, mat4 proj, mat4 inv) {
	float shadow = 0.0;
	float bias = 0.027 + abs(eye.z) * 0.003;
	for (int tap = 1; tap <= 10; tap++) {
		float t = float(tap);
		float travel = 0.05 * t + 0.011 * t*t;
		vec3 p = eye + light*travel;
		vec4 q = proj * vec4(p,1.0);
		vec2 uv = q.xy / q.w * 0.5 + 0.5;
		if (q.w < 0.1 || max(abs(uv.x-0.5),abs(uv.y-0.5)) > 0.5) { break; }
		float gap = -p.z - view_z(uv, inv);
		float hit = smoothstep(bias,bias+0.042,gap) * (1.0-smoothstep(0.17,0.41,gap));
		shadow = max(shadow,hit*(1.0-travel*0.51));
	}
	return shadow*(1.0-smoothstep(11.0,26.0,-eye.z));
}

// A shallow ray from the road catches nearby vehicles, windows and signs.
// Offscreen rays fall back to the wet asphalt material's distant reflections.
vec3 puddles(vec3 image, vec3 eye, vec3 world, mat4 view, mat4 proj, mat4 inv) {
	vec3 normal = view[1].xyz;
	vec3 ray = reflect(normalize(eye), normal);
	float wave = sin(dot(world.xz, vec2(3.1, 31.4)) + TIME * 2.8);
	float swash = sin(dot(world.xz, vec2(-23.7, 64.0)) - TIME * 3.0);
	float roll = sin(dot(world.xz, vec2(2.54,1.83)) + TIME*0.71);
	ray.xy += vec2(wave+0.56*roll, swash+0.7*roll) * mix(0.004,0.0012,smoothstep(6.0,21.0,-eye.z));
	float spread = clamp(1.0 - dot(ray, normal), 0.0, 1.0);
	float puddle = 0.5 + 0.5 * sin(world.x * 0.81 + sin(world.z * 0.58)) * cos(world.z * 0.79);
	float strength = spread * (0.22 + puddle * 0.39) * rain;
	float front = 0.0;
	for (int i = 1; i <= 15; i++) {
		float travel = float(i * i) * 0.097;
		vec3 point = eye + ray * travel;
		vec4 clip = proj * vec4(point, 1.0);
		vec2 at = clip.xy / clip.w * 0.5 + 0.5;
		if (max(abs(at.x - 0.5), abs(at.y - 0.5)) > 0.5) { break; }
		float depth_gap = -point.z - view_z(at, inv);
		if (depth_gap > 0.0 && depth_gap < 0.18 + 0.21 * travel) {
			// Refine the intersection along the ray so reflected edges follow
			// the object continuously as the camera moves between coarse taps.
			float back = travel;
			for (int j=0;j<4;j++) {
				float mid = (front+back)*0.5;
				vec3 probe = eye+ray*mid;
				vec4 projected = proj*vec4(probe,1.0);
				vec2 scan = projected.xy/projected.w*0.5+0.5;
				if (-probe.z > view_z(scan,inv)) {
					back = mid;
					at = scan;
				} else {
					front = mid;
				}
			}
			float edge = max(abs(at.x - 0.5),abs(at.y - 0.5));
			float fade = (1.0 - smoothstep(15.0, 23.0, back))*(1.0-smoothstep(0.45,0.50,edge));
			float mip = 0.94 + 0.074*back + (1.0-puddle)*0.85;
			vec3 reflection = textureLod(frame, at, mip).rgb;
			return mix(image, reflection, strength * fade);
		}
		front = travel;
	}
	return image;
}

// Project every visible surface into the same light-space elevation map.
// Two radii give a contact edge and a soft penumbra on taller blockers.
float cover(vec3 world, float spread, float separation) {
	vec2 tc=(world.xz-gas_sun.xz*(world.y/max(gas_sun.y,0.18))) / 270.0 + 0.5;
	vec2 offset=vec2(.69,-.72)*spread/2048.;
	vec2 roof=vec2(texture(blockers,tc+offset).r,texture(blockers,tc-offset).r)*64.-24.;
	return dot(smoothstep(vec2(separation),vec2(separation+.85),roof-world.yy),vec2(.5));
}

#endif

vec3 lens_color(vec2 uv, float z, vec3 sharp, mat4 inv) {
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Leave the next few blocks in focus. Volumetric scattering already
	// softens the skyline, and the portrait lens has its own focus below.
	float far_field = smoothstep(60.0,180.0,z)*(1.0 - smoothstep(215.0,410.0,z));
#else
	float far_field = smoothstep(19.0,92.0,z)*(1.0 - smoothstep(215.0,410.0,z));
#endif
	float coc = min(1.0,abs(focus_distance-z)/max(z,0.3)*1.25)*aperture;
	// A close, narrow lens keeps the portrait sharp while the street falls
	// gently out of focus. Wide gameplay cameras and manual focus are unchanged.
	float portrait=0.0;
	float focus=focus_distance;
	if (aperture<0.001 && inv[1].y<.42) {
		float target=view_z(vec2(.50,.50),inv);
		focus=target;
		portrait=(1.0-smoothstep(1.10,2.04,target))*(1.0-smoothstep(.32,.42,inv[1].y));
		portrait*=smoothstep(1.08,5.9,z-target);
	}
	coc=max(coc,portrait*.775);
	float radius = max(0.72*far_field, 3.2*coc);
	vec3 blurred = textureLod(frame,uv,radius).rgb;
	vec3 pixel=mix(sharp, blurred, max(0.65*far_field,coc));
	// A small luminance-only detail boost. Keep it below the threshold for
	// light rims around silhouettes, and fade it out during rack focus.
	vec3 luma_weights = vec3(0.2126,0.7152,0.0722);
	float contrast = dot(sharp-textureLod(frame,uv,1.52).rgb,luma_weights);
	float resolve = (1.0-portrait)*(1.0-smoothstep(0.07,0.22,abs(contrast)))*(1.0-far_field)*(1.0-coc);
	pixel += contrast*resolve*(0.235-0.104*rain)*(1.0-rush*0.64);
	// Sample a highlights-weighted disk while the long lens is in use.
	// Drop foreground taps to avoid a dark silhouette around the actor.
	if (coc>0.06) {
		vec2 span = vec2(1.0,1.7778)*coc*0.0059;
		vec3 total = pixel;
		float weight = 1.0;
		for(int i=0; i<20; i++){
			float a = float(i)*2.40;
			vec2 sample_uv = uv + span*sqrt((float(i)+0.5)/20.0)*vec2(sin(a),cos(a));
			float dz=view_z(sample_uv,inv);
			vec3 tap=textureLod(frame,sample_uv,1.6*coc).rgb;
			float w=0.62+min(3.0,dot(tap,tap))*0.41;
			if(z>focus) w*=smoothstep(1.08,1.26,dz/max(0.01,focus));
			total+=tap*w;
			weight+=w;
		}
		pixel=mix(pixel,total/weight,smoothstep(0.06,0.64,coc));
	}
	if(rush>0.04) {
		vec2 vel=(uv-vec2(0.5,0.525))*smoothstep(0.22,0.68,distance(uv,vec2(0.5,0.52)))*rush;
		vec3 trail=textureLod(frame,uv-vel*0.027,1.0).rgb+textureLod(frame,uv-vel*0.055,1.35).rgb;
		pixel=mix(pixel,trail*0.5,0.60*smoothstep(0.01,0.28,length(vel)));
	}
	return pixel;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 image = textureLod(frame, uv, 0.0).rgb;
	float z = view_z(uv, INV_PROJECTION_MATRIX);
	image = lens_color(uv,z,image,INV_PROJECTION_MATRIX);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Forward+ provides real shadow cascades, occlusion, glow, volumetric
	// scattering and wet reflections. The scene copy is linear HDR and still
	// passes through Godot's environment tonemapper after this transparent pass.
	// Keep its headroom for speculars and let the HUD stay in display space.
	vec3 positive = max(image,vec3(0.0));
	vec3 weights = vec3(0.2126,0.7152,0.0722);
	float value = dot(positive,weights);
	vec3 shade_tint = mix(vec3(0.936,0.994,1.085),vec3(0.776,0.934,1.254),after_dark);
	vec3 light_tint = mix(vec3(1.066,1.018,0.968),vec3(1.121,1.027,0.921),evening);
	positive *= mix(shade_tint,light_tint,smoothstep(0.045,0.67,value)*(1.0-rain*0.76));
	positive = mix(vec3(dot(positive,weights)),positive,1.022+after_dark*.086);
	// Apply the toe in luminance to keep the hue of shaded skin intact.
	positive *= mix(.758,1.095,smoothstep(.003,.209,value));
	// Roll off just the upper end of each channel, retaining scene brightness
	// above white for highlight bloom. Avoid clipping vivid primary colors.
	// The brightest signs and headlamps retain an HDR core for glow.
	float hot = after_dark*smoothstep(.43,1.04,max(positive.r,max(positive.g,positive.b)));
	vec3 peak = max(vec3(0.0),positive-0.54);
	positive = min(positive,vec3(0.54)) + peak/(1.0+peak*(1.71-.96*hot));
	vec2 edge = (uv-vec2(0.5,0.50))*vec2(1.06,0.92);
	ALBEDO = max(vec3(0.0),positive)*(1.0-smoothstep(0.058,0.55,dot(edge,edge))*0.31);
#else
	vec3 view_ray = vec3((uv * 2.0 - 1.0) * vec2(INV_PROJECTION_MATRIX[0].x, INV_PROJECTION_MATRIX[1].y), -1.0);
	vec3 eye = view_ray*z;
	vec3 world = (INV_VIEW_MATRIX * vec4(eye, 1.0)).xyz;
	vec3 dir = normalize(mat3(INV_VIEW_MATRIX)*view_ray);
	float shade=0.0;
	float occlusion = 0.0;
	if (z < 62.0) {
		if (rain > 0.0 && abs(world.y) < 0.063) {
			image = puddles(image, eye, world, VIEW_MATRIX, PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
		}
		if (after_dark<0.5 && world.y<32.0) {
			shade=(cover(world,0.25,0.53)*0.72+cover(world,1.83,0.84)*0.28)*(1.0-smoothstep(36.0,62.0,z))*(1.0-rain*0.80);
			float ground=1.0-smoothstep(0.2,0.72,world.y);
			float trim=smoothstep(0.82,1.0,max(image.r,max(image.g,image.b)));
			if (z < 26.0 && rain < 0.5) {
				float contact = local_shadow(eye,mat3(VIEW_MATRIX)*gas_sun.xyz,PROJECTION_MATRIX,INV_PROJECTION_MATRIX)*smoothstep(0.97,2.44,z);
				image *= vec3(1.0)-vec3(0.28,0.245,0.18)*contact*(1.0-shade*0.7);
			}
			image *= mix(vec3(1.0),vec3(0.68,0.77,0.92),shade*(1.0-0.38*ground)*(1.0-trim*0.55));
		}
		vec2 span = vec2(1.0, VIEWPORT_SIZE.x / VIEWPORT_SIZE.y);
		vec2 px = 1.0 / VIEWPORT_SIZE;
		float dx = max(view_z(uv + vec2(px.x, 0.0), INV_PROJECTION_MATRIX), view_z(uv - vec2(px.x, 0.0), INV_PROJECTION_MATRIX));
		float dy = max(view_z(uv + vec2(0.0, px.y), INV_PROJECTION_MATRIX), view_z(uv - vec2(0.0, px.y), INV_PROJECTION_MATRIX));
		float contour = smoothstep(0.035, 0.095, max(dx, dy) / z - 1.0);
		image *= 1.0 - vec3(0.08, 0.07, 0.05) * contour * (1.0 - smoothstep(11.0, 42.0, z));
		for (int i = 0; i < 6; i++) {
			float a = float(i) * 2.40;
			// Limit the projected footprint near a face. Street-scale taps
			// otherwise sample across the jaw and draw silhouettes on the neck.
			float r = (0.036 + float(i) * 0.038)*mix(0.13,1.0,smoothstep(1.2,4.3,z));
			vec2 offset = vec2(cos(a), sin(a)) * span * max(1.5 / VIEWPORT_SIZE.x, r * 0.5 * PROJECTION_MATRIX[0].x / z);
			float pair = horizon(uv + offset, z, r, INV_PROJECTION_MATRIX) + horizon(uv - offset, z, r, INV_PROJECTION_MATRIX);
			occlusion += max(0.0, pair - 0.10);
		}
		occlusion *= mix(.18,1.0,smoothstep(1.20,3.68,z))*(1.0 - smoothstep(20.0, 50.0, z)) / 6.0;
	}
	image *= 1.0 - vec3(0.74,0.68,0.54)*min(0.78,occlusion);
	// Scatter saturated light around marquees and lamps. The inner lobe
	// stays narrow so nearby faces and painted lettering retain detail.
	vec3 tight=textureLod(frame,uv,2.25).rgb;
	vec3 wide=textureLod(frame,uv,4.6).rgb;
	float hot=smoothstep(0.55-after_dark*0.31,0.93,max(tight.r,max(tight.g,tight.b)));
	float broad=smoothstep(0.58-after_dark*0.25,0.96,max(wide.r,max(wide.g,wide.b)));
	vec3 bloom=(tight*tight*hot*0.32+wide*broad*0.44)*(0.32+after_dark*0.82+evening*0.16);
	image+=bloom*(1.0-image);
	// The outdoor exposure curve holds detail in the upper range while
	// keeping peach light separate from the cooler street bounce.
	vec3 weights=vec3(0.23,0.66,0.11);
	float luma=dot(image,weights);
	vec3 cold=mix(vec3(0.91,0.963,1.075),vec3(0.94,1.04,1.12),after_dark);
	vec3 warm=mix(vec3(1.044,1.015,0.977),vec3(1.091,1.01,0.928),evening);
	image *= mix(cold,warm,smoothstep(0.15,0.82,luma)*(1.0-rain*0.82));
	image = mix(vec3(dot(image,weights)),image,1.024+0.049*after_dark);
	image += 0.144*(image-0.42)*(1.0-abs(image*2.0-1.0));
	image=max(image,vec3(0.0));
	vec3 excess = max(image-0.78,vec3(0.0));
	image = min(image,vec3(0.78)) + excess/(1.0+excess*1.38);
	// A short stack of light samples makes sunbreaks through the gaps
	// between blocks, including the shafts cast by off-screen roofs.
	if(after_dark<0.5 && rain<0.5) {
		vec3 body=normalize(gas_sun.xyz);
		float near_sun=max(0.0,dot(dir,body));
		float scatter=0.0;
		if(near_sun>0.42) {
			float length_m = min(40.0,length(eye));
			vec3 step_ray=dir*length_m/8.0;
			for(int i=0;i<8;i++){
				vec3 sample_pos=CAMERA_POSITION_WORLD+(float(i)+0.45)*step_ray;
				scatter+=1.0-cover(sample_pos,2.4,0.32);
			}
			scatter*=length_m/320.0;
		}
		vec3 gilt=mix(vec3(1.0,0.71,0.40),vec3(1.0,0.49,0.23),evening);
		float dust=(pow(near_sun,7.0)*0.16+pow(near_sun,31.0)*0.25);
		image+=gilt*(1.0-image)*(scatter*dust+0.16*pow(near_sun,50.0)*(1.0-0.55*shade));
	}
	vec2 p=(uv-vec2(0.5,0.50))*vec2(1.06,0.92);
	image *= 1.0 - smoothstep(0.054,0.53,dot(p,p))*0.235;
	ALBEDO = image;
#endif
	ALPHA = 1.0;
}
