shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec4 tint : source_color;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform int surface = 0;
varying vec3 p;
varying vec3 local_n;

void vertex() {
	p = VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local_n = NORMAL;
}
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 reflected = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n);
	vec3 sky = mix(vec3(0.085,0.04,0.09),vec3(0.36,0.62,0.79),smoothstep(-0.18,0.38,reflected.y));
	float edge = 1.0-clamp(dot(n,VIEW),0.0,1.0);
	vec2 uv = abs(local_n.y)>0.6 ? p.xz : (abs(local_n.x)>0.6 ? p.zy : p.xy);
	float grain_a = texture(grain,uv*1.10).r-0.5;
	float grain_b = texture(grain,uv*5.5).r-0.5;
	float grazing = smoothstep(0.72,1.0,edge);
	vec3 pigment = tint.rgb;
	float rough = 0.59;
	vec3 illumination = vec3(0.0);
	if(surface==0) {
		// Moulded, pebbled vinyl over the wooden cabinets.
		pigment *= 0.96+grain_a*0.36+grain_b*0.51;
		rough = 0.58+grain_a*0.23;
		illumination = sky*(0.029+0.13*grazing);
		n = normalize(n+vec3(grain_b,grain_a,0.0)*0.18);
	}else if(surface==1) {
		// Recessed perforations on a rolled steel driver basket.
		vec2 cell = uv*49.0;
		cell.x += mod(floor(cell.y),2.0)*0.5;
		float d = length(fract(cell)-0.5);
		float detail = 1.0-smoothstep(0.19,0.88,49.0*length(fwidth(uv)));
		float holes = (1.0-smoothstep(0.22,0.34,d))*detail;
		float rim = (1.0-smoothstep(0.01,0.09,abs(d-0.34)))*detail;
		float rings = cos(length(uv)*176.0)*(1.0-smoothstep(0.003,0.018,length(fwidth(uv))));
		pigment *= (0.93+0.14*rings-0.67*holes+0.14*grain_a);
		illumination = sky*(0.061+0.14*edge+0.17*rim)*(1.0-holes);
		rough = 0.35;
		METALLIC = 0.39;
	}else if(surface==2) {
		// Brushed champagne and nickel hardware catches the horizon.
		float lines = texture(grain,uv*vec2(0.14,9.0)).r-0.5;
		float shine = smoothstep(0.78,0.93,sin(reflected.y*9.1+0.35));
		pigment *= 0.94+lines*0.19+grain_a*0.11;
		illumination = pigment*(sky*0.44+0.10+0.24*shine+0.13*grazing);
		METALLIC = 0.66;
		rough = 0.22+lines*0.10;
	}else{
		// Radiating grooves in the turntable mat.
		float r = length(p.xz);
		float rings = sin(r*213.0)*(1.0-smoothstep(0.003,0.025,fwidth(r)));
		float diamond = sin(uv.x*66.0)*sin(uv.y*66.0);
		pigment *= 0.91+0.12*rings+0.095*diamond+grain_a*0.27;
		illumination = sky*(0.034+0.11*edge);
		rough = 0.39;
	}
	ALBEDO = pigment;
	ROUGHNESS = rough;
	EMISSION = illumination;
	NORMAL = n;
}
