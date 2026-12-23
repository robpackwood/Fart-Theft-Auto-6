shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool wet = false;
varying vec2 street;
varying float cast;

void vertex() {
	// The plane is six millimetres above the top of the asphalt.
	VERTEX.y -= 0.016;
	street = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
	cast = mineral_hash(floor(MODEL_MATRIX[3].xz/23.0));
}

void fragment() {
	vec2 p = UV-0.5;
	float radius = length(p);
	float footprint = max(length(dFdx(p)),length(dFdy(p)));
	float nearby = 1.0-smoothstep(0.018,0.087,footprint);
	float grain = aggregate_relief(grit,street*0.67);
	if (radius>0.49) discard;
	float seam = 1.0-smoothstep(0.004,0.013,abs(radius-0.415));
	float edge = 1.0-smoothstep(0.006,0.021,abs(radius-0.45));
	// Two foundry patterns. Model the bearing faces of the ribs with a
	// tangent-space slope so they catch vehicle lights even in dry weather.
	vec2 lattice = vec2(p.x+p.y,p.y-p.x)*0.7071;
	vec2 cell = fract(lattice*(cast>0.45 ? 12.0 : 16.0))-0.5;
	vec2 relief = abs(cell);
	float profile = max(relief.x,relief.y);
	float diamonds = 1.0-smoothstep(0.24,0.38,profile);
	float badge = 1.0-smoothstep(0.094,0.105,radius);
	vec2 lifting = abs(p)-vec2(0.317,0.0);
	float socket = (1.0-smoothstep(0.011,0.019,abs(lifting.x)))*(1.0-smoothstep(0.039,0.049,lifting.y));
	float plate = (1.0-smoothstep(0.35,0.38,radius))*(1.0-badge)*(1.0-socket);
	float tread = diamonds*plate*nearby;
	vec2 ramp = relief.x>relief.y ? vec2(sign(cell.x),0) : vec2(0,sign(cell.y));
	ramp = vec2(ramp.x-ramp.y,ramp.x+ramp.y)*0.089;
	ramp *= plate*(1.0-smoothstep(0.018,0.098,abs(profile-0.29)));
	float groove = 1.0-smoothstep(0.003,0.008,abs(radius-0.113));
	float rust = smoothstep(0.35,0.84,mineral_field(street*8.0)+grain+cast*0.18);
	rust *= 0.51+0.41*edge-0.31*tread;
	vec3 iron = mix(vec3(0.166,0.185,0.202),vec3(0.39,0.208,0.113),rust);
	iron *= 0.92+grain*1.34+0.13*cast;
	vec3 finish = iron*(1.0-seam*0.72-groove*0.43-socket*0.81)+vec3(edge*0.034+tread*0.073+badge*0.018);
	ALBEDO = art_color(finish*(wet ? 0.71 : 1.0));
	vec2 radial = p/max(radius,0.01);
	vec2 rim = radial*sign(radius-0.45)*edge*0.14;
	NORMAL_MAP = vec3(vec2(0.5)+(ramp+rim+grain*0.13)*nearby,1.0);
	NORMAL_MAP_DEPTH = 1.0;
	METALLIC = (0.57+0.13*tread)*(1.0-rust)*(1.0-socket);
	ROUGHNESS = clamp((wet ? 0.35 : 0.69)+rust*0.19-tread*0.13,0.15,0.97);
	AO = 1.0-0.26*seam-0.66*socket-0.18*groove;
}
