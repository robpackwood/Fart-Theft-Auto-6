#ifndef GAS_PLANAR_SLOPE
#define GAS_PLANAR_SLOPE
vec2 planar_slope(vec2 dx,vec2 dy,float height){
	// Resolve a screen-space height slope in the flat XZ road tangent
	// frame. Clamp at grazing angles so a crack cannot sparkle at speed.
	float det=dx.x*dy.y-dy.x*dx.y;
	vec2 slope=vec2(dFdx(height)*dy.y-dFdy(height)*dx.y,dFdy(height)*dx.x-dFdx(height)*dy.x);
	return clamp(slope*sign(det)/max(1.e-9,abs(det)),vec2(-.36),vec2(.36));
}
#endif
