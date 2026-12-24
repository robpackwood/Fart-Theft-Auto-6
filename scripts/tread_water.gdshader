shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/surface_grain.gdshaderinc"
#include "res://scripts/ground_weather.gdshaderinc"
#include "res://scripts/traffic_wear.gdshaderinc"
#include "res://scripts/rain_contact.gdshaderinc"

global uniform vec4 gas_sun;
uniform float clock;
varying vec3 state;
varying flat vec3 ink;
varying float visibility;

// A fixed footprint of rubber on the asphalt, independent of the
// screen pixel size. Average out the grit smaller than the tread.
float collection(vec2 p,float film){
	vec2 dist=mod(p+11.5,23.)-11.5;
	vec2 lane=abs(dist.x)<abs(dist.y)?vec2(dist.x,p.y):vec2(dist.y,p.x);
	float centre=max(abs(dist.x),abs(dist.y));
	float rut=wheel_wear(lane,.0,.72).x*smoothstep(3.44,5.13,centre);
	float shoulder=smoothstep(2.84,4.5,abs(lane.x));
	return basin_water(p,ground_drift(p),rut,shoulder,.0,.096,film);
}

void vertex(){
	vec3 contact=MODEL_MATRIX[3].xyz;
	float age=max(.0,clock-INSTANCE_CUSTOM.x);
	float power=INSTANCE_CUSTOM.y;
	float film=INSTANCE_CUSTOM.z;
	float side=sign(INSTANCE_CUSTOM.w);
	bool stop_lamp=abs(INSTANCE_CUSTOM.w)>2.5;
	bool first=abs(INSTANCE_CUSTOM.w)>1.5 && !stop_lamp;
	float salt=mineral_hash(floor(contact.xz*49.3));
	float kind=round(UV2.x);
	bool plume=kind>3.5;
	bool drop=kind>1.5 && !plume;
	bool sheet=kind<1.5;
	bool lateral=mod(kind,2.)<.5;
	float amount=.0;
	float scatter=fract(salt*51.351+UV2.y*42.9784);
	vec3 world=contact;
	if(age<.647 && !(first && !lateral)){
		float pool=collection(contact.xz,film);
		float wet=smoothstep(.097,.86,film);
		float lift=(.206+.794*sqrt(pool))*(.39+.61*wet);
		float force=(.23+.77*power)*(.884+.2*salt);
		float volume=(.136*wet+pool*film*.864)*force;
		if(first)volume*=mix(.25,.92,pool);
		vec3 launch=VERTEX;
		float radius=UV2.y;
		float random=scatter;
		float drag=sheet?2.035:(plume?8.76:6.43-3.54*radius);
		float reach=(1.-exp(-drag*age))/drag;
		launch*=force*vec3(.32+.68*lift,.22+.78*lift,.55+.45*lift);
		float scale=sheet?1.:.72+.54*random;
		if(drop)launch.y*=.84+.59*fract(radius*36.63+salt*11.28);
		launch*=scale;
		// Dampen broad sheets first. Gravity and the air separate
		// the fine spray from the larger drops along the torn rim.
		vec3 motion=launch*reach;
		motion.y-=9.81*(age-reach)/drag;
		motion.x+=lateral?.103:.0;
		motion.z+=lateral?.012:.114;
		if(sheet){
			if(lateral)motion.z+=(UV.x-.5)*.562;
			else motion.x+=(.5-UV.x)*.207;
			motion.y+=age*.094*sin(salt*33.14+UV.x*28.3);
		}else{
			motion.z+=(random-.5)*(.243+1.04*reach);
			motion.x+=(fract(random*13.13)-.5)*(.171+.92*reach);
		}
		if(drop)motion.z+=.15*(random-.5);
		if(plume){
			// Fine droplets mix into the turbulent air behind the tyre.
			motion.y=.043+age*(.42+.85*random)-.63*age*age;
			motion.z+=age*.776;
		}
		vec3 across=MODEL_MATRIX[0].xyz*side;
		vec3 back=MODEL_MATRIX[2].xyz;
		world+=across*motion.x+vec3(.0,motion.y,.0)+back*motion.z;
		float floor_fade=smoothstep(-.016,.009,motion.y+.011);
		float distance_fade=1.-smoothstep(25.,33.,length(CAMERA_POSITION_WORLD-contact));
		float life=plume?.642:(drop?.546:.313);
		amount=volume*floor_fade*distance_fade*(1.-smoothstep(life*.32,life,age));
		if(!sheet){
			vec2 offset=UV*2.-1.;
			if(plume){
				vec2 size=vec2(.117,.047)+vec2(.736,.436)*age;
				world+=mat3(INV_VIEW_MATRIX)*vec3(offset*size*(.54+.64*radius),.0);
			}else{
				vec3 vel=(launch.x*across+launch.z*back+vec3(.0,launch.y,.0))*exp(-drag*age)-vec3(.0,9.81*reach,.0);
				vec2 drift=(mat3(VIEW_MATRIX)*vel).xy;
				vec2 dir=normalize(drift+vec2(.0001));
				float width=.00096+.0029*radius;
				vec2 streak=offset.y*dir*(width+.0032*length(drift))+offset.x*vec2(-dir.y,dir.x)*width;
				world+=mat3(INV_VIEW_MATRIX)*vec3(streak,.0);
			}
		}
	}
	visibility=amount;
	state=vec3(age,salt,kind);
	vec3 sky=mix(vec3(.452,.518,.624),vec3(.764,.804,.837),gas_sun.w);
	if(drop)sky=mix(sky,vec3(.912,.945,.96),.136+.69*scatter);
	if(stop_lamp)sky+=vec3(.391,-.093,-.087)*(1.-smoothstep(.017,.176,age))*(1.-gas_sun.w*.69);
	ink=art_color(sky);
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
}

void fragment(){
	vec2 uv=UV*2.-1.;
	float density;
	if(state.z>3.5){
		float mist=max(.0,1.-dot(uv,uv));
		density=mist*mist*.127;
	}else if(state.z>1.5){
		float edge=1.-smoothstep(.12,.992,dot(uv,uv));
		density=(.32+.608*pow(clamp(.5-uv.x*.63-uv.y*.35,.0,1.),3.))*edge;
	}else{
		float edge=smoothstep(.0,.136,min(UV.x,1.-UV.x));
		vec2 st=UV*vec2(11.15,7.47)+state.y*78.13;
		float fleck=mineral_field(st)+.291*mineral_field(st*2.91);
		float drift=state.x*1.58;
		float rupture=smoothstep(.18,.428,fleck-drift+.15*(1.-UV.y));
		float halo=(1.-smoothstep(.0,.152,abs(fleck-drift-.36)))*.28;
		// Progressively break the sheet up into glints and holes.
		density=edge*rupture*(.128+halo+.184*fleck)*smoothstep(.0,.12,UV.y)*(1.-smoothstep(.73,1.,UV.y));
	}
	ALBEDO=ink;
	ALPHA=clamp(density*visibility,.0,.84);
}
