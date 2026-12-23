// Physical and visual boundaries are also tested against River in river.gd.
float river_mid(float z) {
	return 138.0+1.94*sin(z*.032)+1.17*sin(z*.056+.28);
}
float river_radius(float z) {
	return 11.45+1.12*sin(z*.041+.51)+.94*cos(z*.019-.41);
}
float river_bank(vec2 p) {
	return river_radius(p.y)-abs(p.x-river_mid(p.y));
}
float bridge_edge(vec2 p) {
	float d=p.x-138.0;
	float z=abs(p.y);
	if(z>590.0){
		float highway=p.y>0.0?602.93+.121*d+.00181*d*d:-605.62+.20*d-.00243*d*d;
		return abs(p.y-highway)-7.3;
	}
	if(z<92.0)return min(z,abs(z-69.0))-6.3;
	return abs(mod(z-69.0,92.0)-46.0)-6.3;
}
