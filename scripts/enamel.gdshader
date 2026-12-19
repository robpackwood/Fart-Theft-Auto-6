shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 paint : source_color = vec4(0.86,0.29,0.03,1.0);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float age : hint_range(0.,1.) = 0.45;
uniform float polish : hint_range(0.,1.) = 0.35;

void fragment(){
	vec2 uv = UV;
	float scale = max(length(dFdx(uv)), length(dFdy(uv)));
	float close = 1.0-smoothstep(0.002,0.018,scale);
	float grit = texture(grain,uv*2.85).r;
	float stipple = texture(grain,uv*13.0).r;
	float wash = texture(grain,uv*vec2(3.12,.44)).r;
	float scrape = texture(grain,uv*vec2(1.43,17.1)).r;
	float wear = max(0.,COLOR.r);
	float scour = smoothstep(.55,.71,mix(grit,stipple,.26)+wear*.37+age*.22);
	float scratch = smoothstep(.69,.76,scrape+grit*.18+age*.24);
	float raw = clamp(scour+scratch*.45,0.,1.);
	float dust = (1.-smoothstep(.04,.33,wash))*age;
	vec3 coat = paint.rgb*(1.+(.35*grit-.13)-dust*.35+close*(stipple-.4)*.18);
	vec3 steel = mix(vec3(.075,.07,.061),vec3(.56,.58,.61),stipple);
	ALBEDO = mix(coat, steel,raw);
	ROUGHNESS = clamp(polish+grit*.22+wash*.14+raw*.13+dust*.21,.15,.96);
	METALLIC = mix(.22,.89,raw);
	CLEARCOAT = .34*(1.-raw);
	CLEARCOAT_ROUGHNESS = .42;
	float relief = (grit+stipple*.62-raw*.45);
	vec3 bump = vec3(dFdx(relief),dFdy(relief),0.);
	NORMAL = normalize(NORMAL - bump*.095*close);
}
