shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, world_vertex_coords;
global uniform vec4 gas_sun;
varying float elevation;

void vertex() {
	elevation = VERTEX.y;
	VERTEX.xz -= gas_sun.xz * (VERTEX.y / max(gas_sun.y, 0.18));
}

void fragment() {
	// Stay out of the nonlinear toe of the Compatibility framebuffer.
	// A separate coverage channel also preserves thin ground-level casters.
	ALBEDO = vec3(0.375 + clamp(elevation, 0.0, 40.0) / 64.0, 1.0, 0.0);
}
