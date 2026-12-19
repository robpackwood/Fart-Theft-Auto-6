shader_type spatial;
uniform sampler2D finish_map : repeat_enable,filter_linear_mipmap;
uniform bool night = false;
varying vec3 wheel;

void vertex() {
	wheel = VERTEX;
}

void fragment() {
	float radius = length(wheel.yz);
	float lip = smoothstep(0.195,0.204,radius);
	float face = smoothstep(0.061,0.080,abs(wheel.x));
	float hub = 1.0 - smoothstep(0.028,0.050,radius);
	vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW,normalize(NORMAL));
	float streak = 1.0 - smoothstep(0.013,0.19,abs(ray.y-0.23));
	float glint = smoothstep(0.24,0.88,ray.y);
	float mill = (1.0-smoothstep(0.0007,0.005,fwidth(radius)))*sin(radius*1695.0);
	float ring = abs(radius-0.193);
	float bevel = 1.0-smoothstep(0.001,0.004+fwidth(radius),ring);
	float angle = atan(wheel.y,wheel.z+0.00001);
	float spokes = smoothstep(0.79,1.0,cos(angle*5.0))*smoothstep(0.09,0.17,radius);
	vec3 metal = mix(vec3(0.019,0.024,0.047),vec3(0.49,0.56,0.69),max(lip,face));
	ALBEDO = mix(metal,vec3(0.035,0.047,0.084),hub)*(1.0+mill*0.14-0.31*bevel);
	float residue = texture(finish_map,wheel.yz*2.4).r;
	float brake_dust = smoothstep(0.21,0.76,residue)*(1.0-0.74*lip)*(1.0-0.52*face);
	ALBEDO = mix(ALBEDO,vec3(0.078,0.070,0.065),0.34*brake_dust);
	METALLIC = 0.68-brake_dust*0.21;
	ROUGHNESS = 0.22+0.043*mill+0.09*bevel+brake_dust*0.26;
	EMISSION = vec3(0.79,0.90,1.0) * (0.15*lip + streak*0.44 + 0.41*glint + face*(0.061+spokes*0.092)) * (night ? 0.32 : 0.94)*(1.0-0.62*brake_dust);
}
