shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/block_light.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
global uniform vec4 gas_sun;
varying vec3 local;
void vertex(){
	local = VERTEX;
	// Lower the pressed cover into each sill without pulling the
	// knuckles away from the wheel centres or the exits from the valance.
	float clearance = length(MODEL_MATRIX[1].xyz);
	float axle = (1.-smoothstep(.22,.44,abs(abs(local.z)-1.318)))
		*smoothstep(.568,.748,abs(local.x))*smoothstep(.155,.269,local.y);
	float rear = smoothstep(1.83,2.16,local.z);
	float wheel = mix(.306,.376,smoothstep(.62,1.13,clearance));
	float y = (local.y+(wheel-.293)*axle)/clearance;
	VERTEX.y = mix(VERTEX.y,y,max(axle,rear));
}
void fragment(){
	float role = floor(UV.x+.5);
	float metal = float(role==3. || role==5. || role==6.);
	float seal = float(role==4.);
	float bronze = float(role==5.);
	vec2 uv = local.xz + vec2(.46,.77)*local.y;
	float salt = texture(grain,uv*1.07).g;
	float film = texture(grain,uv*vec2(3.78,1.237)).r;
	float polish = texture(grain,uv*vec2(14.,2.17)).r;
	vec3 ray = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float d = max(length(dFdx(ray)),length(dFdy(ray)));
	vec3 sky = reflected_block(ray,d,.116-.065*metal,gas_sun.w);
	vec3 paint = art_color(COLOR.rgb);
	float grime = clamp(.05+.46*salt+.27*film,.0,.78);
	paint *= .67+.48*film+.38*(polish-.5);
	float road_dirt = smoothstep(.46,.72,salt*.62+film*.31+polish*.17);
	paint *= 1.-.26*road_dirt;
	paint += art_color(vec3(.114,.088,.061))*road_dirt;
	vec3 tint = art_color(vec3(.312,.261,.208));
	ALBEDO = mix(paint,paint*tint*2.4,.43*grime);
	METALLIC = (.44+metal*.39)*(1.-seal)*(1.-.38*grime);
	ROUGHNESS = clamp(.565-.281*metal+.142*seal+.228*grime-.117*(polish-.5),.21,.94);
	EMISSION = sky*(.052+.332*metal)*COLOR.rgb*(1.-grime*.65)
		*mix(vec3(1.),vec3(1.,.89,.81),bronze);
}
