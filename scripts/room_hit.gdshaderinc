// Window-local ray casting. XY is a fraction of one bay, Y points up
// and Z runs from the glass toward the rear wall. Use the same intersections
// for both the island windows and the walk-up displays.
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
