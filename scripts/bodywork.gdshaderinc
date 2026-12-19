// All body surfaces, including the distant shell, share the same three
// contacts. Nothing is copied from the model or uploaded on a quiet frame.
instance uniform float chassis_ratio : instance_index(7) = 1.0;
instance uniform vec4 crush_a : instance_index(11) = vec4(0.0);
instance uniform vec4 crush_b : instance_index(12) = vec4(0.0);
instance uniform vec4 crush_c : instance_index(13) = vec4(0.0);

// Registration-specific grain offset, patina and pigment. The same
// coordinates apply to glass, brightwork and paint on a shared mesh.
instance uniform vec4 body_finish : instance_index(15) = vec4(0.32,0.58,0.5,0.68);
instance uniform float crash_flex : instance_index(14) = 0.0;

vec3 chassis_point(vec3 v, bool sedan) {
	return sedan ? vec3(-v.z*1.065, v.y*0.94, v.x*0.94) : v;
}

// One continuous displacement across seams, brightwork and the light buckets.
// Bias a compression along the bumper into an upward fold on the deck.
vec3 crease(vec3 p, vec4 hit) {
	vec3 delta = p-hit.xyz;
	float end = step(1.95*chassis_ratio,abs(hit.z));
	float along = mix(delta.x,delta.z,end);
	float across = mix(delta.z,delta.x,end);
	vec3 span = vec3(along,1.54*delta.y,across*mix(0.84,1.0,end));
	float weight = hit.w*(1.0-smoothstep(0.05,0.57+0.71*hit.w,length(span)));
	float crash = smoothstep(0.31,0.96,hit.w);
	vec2 inward = -mix(vec2(sign(hit.x),0.0),vec2(0.0,sign(hit.z)),end);
	float buckle = sin(13.0*across+16.0*delta.y+along*3.2+1.5*sin(delta.y*6.0-across*5.0));
	float depth = weight*(mix(0.174,0.327,end)+0.029*buckle);
	float ridge = smoothstep(0.63,0.90,p.y);
	float lift = weight*(ridge*(0.119+0.067*buckle)-0.052+0.029*buckle);
	vec3 movement = vec3(inward.x*depth,lift,inward.y*depth);
	if (crash > 0.0 && end > 0.5) {
		// The outer skin folds back at the crumple zone; the upper deck
		// rises in two offset ridges. Keep the cowl and roof fixed.
		float station=p.z/max(chassis_ratio,0.8);
		float deck = smoothstep(1.16,1.75,station*sign(hit.z));
		float shoulder = 1.0-smoothstep(0.14,1.35,abs(across));
		float fold = max(0.0,1.0-abs(abs(station)-1.765+across*0.21)*3.9);
		float foldback = max(0.0,1.0-abs(abs(station)-1.97+across*0.24)*8.2);
		float pinch = sin(8.1*across+delta.y*2.1+along*9.8);
		float stress = crash*deck*shoulder*(1.0-smoothstep(0.64,1.14,abs(p.x))*0.83);
		movement.y += stress*ridge*(0.031-0.083*foldback+fold*(0.194+pinch*0.056+crash_flex*0.046));
		// Lower apron pulled off the clips at one end. The remaining
		// fastener acts as a hinge while the loose section oscillates.
		float loose = crash*crash*(1.0-smoothstep(0.32,0.45,p.y))*deck;
		float tether = 0.49+0.46*clamp(p.x,-1.0,1.0)*sign(hit.x+0.01);
		loose *= tether;
		movement.y -= loose*(0.152+0.037*crash_flex);
		movement.z += loose*sign(hit.z)*(0.275+0.079*crash_flex);
		movement.x += loose*sign(hit.x+0.01)*0.086;
	} else if (crash > 0.0) {
		float sill = (1.0-smoothstep(0.29,0.51,p.y))*weight;
		movement.y -= 0.116*sill;
		movement.x += sign(hit.x)*sill*0.21;
	}
	return movement;
}

vec3 crush(vec3 v, bool sedan) {
	if (crush_a.w == 0.0) { return v; }
	vec3 p = chassis_point(v,sedan);
	vec3 change = crease(p,crush_a);
	if (crush_b.w > 0.0) { change += crease(p,crush_b); }
	if (crush_c.w > 0.0) { change += crease(p,crush_c); }
	change.y = max(change.y, min(0.0,0.075-p.y));
	change = clamp(change,vec3(-0.32,-0.25,-0.44),vec3(0.32,0.39,0.44));
	return v + (sedan ? vec3(change.z/0.94,change.y/0.94,-change.x/1.065) : change);
}

vec4 nearest_hit(vec3 p) {
	vec4 zone = crush_a;
	if (crush_b.w > 0.0 && distance(p,crush_b.xyz)<distance(p,zone.xyz)) { zone = crush_b; }
	if (crush_c.w > 0.0 && distance(p,crush_c.xyz)<distance(p,zone.xyz)) { zone = crush_c; }
	return zone;
}

// Anti-aliased, kinked radial cracks with short connections between spokes.
// The pattern stays fixed to the glass as the camera orbits and the car rolls.
float splinters(vec2 xy, float strength, float pixel) {
	float radius = max(0.0001,length(xy));
	float bearing = atan(xy.y,xy.x+0.0001);
	float wander = sin(radius*43.0+3.0*bearing)*0.19+sin(radius*112.0)*0.061;
	float phase = bearing*(17.0/TAU)+wander+sin(bearing*7.0)*0.22;
	float ray = abs(fract(phase+0.5)-0.5)*radius*(TAU/17.0);
	float fade = smoothstep(0.35,1.0,strength);
	float span = 0.16+0.53*fade+0.21*sin(floor(phase+0.5)*21.52);
	float edge = 1.0-smoothstep(span*0.42,span,radius);
	float ring = radius+0.013*sin(7.0*bearing)+0.005*sin(14.0*bearing);
	float bands = abs(fract(ring*16.0)-0.5)/16.0;
	float bridge = (1.0-smoothstep(0.035,0.24,radius))*smoothstep(-0.63,0.23,cos(phase*0.97+floor(ring*16.0)*5.3));
	float width = max(0.002,pixel*0.67);
	float cut = 1.0-smoothstep(0.001,0.001+width,ray);
	float cross_cut = 1.0-smoothstep(0.0,0.001+width,bands);
	float shard = max(cut*edge,cross_cut*bridge);
	return fade * max(1.0-smoothstep(0.018,0.045,radius),shard*min(1.0,0.013/width));
}
