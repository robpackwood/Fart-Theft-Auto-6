// Mesh vertex paint and the procedural illustrations were authored in sRGB.
// Convert once, before lighting. Godot already converts source_color inputs.
#ifndef GAS_CITY_PALETTE
#define GAS_CITY_PALETTE
vec3 art_color(vec3 paint) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return paint;
#else
	vec3 c = max(paint, vec3(0.0));
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThanEqual(c, vec3(0.04045)));
#endif
}
#endif
