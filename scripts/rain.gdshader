shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

varying vec3 world;
varying flat float plane_distance;
varying flat vec2 right_axis;
global uniform vec4 gas_front;
uniform float strength = 0.0;
uniform vec2 wind_shear = vec2(0.0);

float hash_id(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	plane_distance = length(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz);
	right_axis = normalize(MODEL_MATRIX[0].xz);
}

void fragment() {
	// Keep each drop in a continuous column, including when looking
	// down a street at an oblique angle. Wind bends the whole column.
	float close_sheet=1.0-smoothstep(5.0,9.0,plane_distance);
	float far_sheet=smoothstep(10.0,27.0,plane_distance);
	float lean=dot(right_axis,wind_shear)+.029;
	float along=dot(world.xz,right_axis);
	float drift=sin(TIME*.87+plane_distance*.33)*.043;
	float u=(along+world.y*lean+drift)*mix(5.8,3.65,close_sheet)+plane_distance*3.74;
	float random_speed=hash_id(vec2(floor(u),round(plane_distance)));
	float fall=world.y+TIME*(9.8+random_speed*4.2);
	float v=fall*mix(1.54,1.02,far_sheet)+random_speed*143.0;
	vec2 cell=floor(vec2(u,v));
	float seed=hash_id(cell);
	float weight=mix(.907,.49,gas_front.y)+(.17*far_sheet+.31*close_sheet)*(.22+.78*gas_front.y);
	float radius=.021+.035*random_speed;
	float footprint=clamp(fwidth(u),.004,.41);
	float core=1.0-smoothstep(.0,radius+footprint*.5,abs(fract(u)-(.09+.82*seed)));
	float intensity=core*min(1.0,1.7*radius/footprint);
	float phase=fract(v);
	float length_drop=((.27+.36*seed)*(.51+.49*gas_front.y))*(1.0-.57*close_sheet);
	float tail=smoothstep(.05,.15,phase)*(1.0-smoothstep(.139,.151+length_drop,phase));
	// A short bright head and a softer tail, attenuated through haze.
	float bead=1.-smoothstep(.0,.063,abs(phase-.136));
	ALBEDO = mix(vec3(.62,.726,.864),vec3(.89,.936,1.),bead);
	ALPHA = intensity*tail*step(weight,seed)*strength*(.91+.32*bead-.47*close_sheet)*(1.-.37*far_sheet*gas_front.z);
}
