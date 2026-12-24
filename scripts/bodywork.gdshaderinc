// All body surfaces, including the distant shell, share the same three
// contacts. Nothing is copied from the model or uploaded on a quiet frame.
#include "res://scripts/object_values.gdshaderinc"
OBJECT_VALUE float chassis_ratio OBJECT_SLOT(7) = 1.0;
OBJECT_VALUE vec4 crush_a OBJECT_SLOT(11) = vec4(0.0);
OBJECT_VALUE vec4 crush_b OBJECT_SLOT(12) = vec4(0.0);
OBJECT_VALUE vec4 crush_c OBJECT_SLOT(13) = vec4(0.0);

// Registration-specific grain offset, patina and pigment. The same
// coordinates apply to glass, brightwork and paint on a shared mesh.
OBJECT_VALUE vec4 body_finish OBJECT_SLOT(15) = vec4(0.32,0.58,0.5,0.68);
OBJECT_VALUE float crash_flex OBJECT_SLOT(14) = 0.0;

vec3 chassis_point(vec3 v, bool sedan) {
	return sedan ? vec3(-v.z*1.065, v.y*0.94, v.x*0.94) : v;
}

// Bend a single sheet shared by panels, badges, seams and lamp buckets.
// The bumper moves primarily inwards. Its mounts separate below the
// reinforcement. The broad compression fold stops short of the glass.
vec3 crease(vec3 p, vec4 hit) {
	vec3 delta=p-hit.xyz;
	float end=step(1.95*chassis_ratio,abs(hit.z));
	float across=mix(delta.z,delta.x,end);
	float along=mix(delta.x,delta.z,end);
	float radius=length(vec3(along,1.41*delta.y,across*mix(.81,1.,end)));
	float weight=hit.w*(1.-smoothstep(.043,.486+.703*hit.w,radius));
	float crash=smoothstep(.31,.96,hit.w);
	float bulge=sin(6.3*across+10.1*delta.y+along*3.7+.52*sin(delta.y*4.-across*3.));
	float depth=weight*(mix(.159,.288,end)+.014*bulge*crash);
	float ridge=smoothstep(.637,.986,p.y);
	float lift=weight*(.062*ridge-.034+.011*crash*bulge);
	vec3 inward=-mix(vec3(sign(hit.x),.0,.0),vec3(.0,.0,sign(hit.z)),end);
	vec3 movement=inward*depth+vec3(.0,lift,.0);
	if (crash>.0 && end>.5) {
		float station=p.z*sign(hit.z)/max(chassis_ratio,.8);
		float zone=smoothstep(1.11,1.84,station);
		float corner=1.-smoothstep(.154,1.171,abs(across));
		float under_glass=1.-smoothstep(1.02,1.244,p.y);
		float rail=1.-.68*smoothstep(.621,1.023,abs(p.x));
		// Lift the centre of the hood more than the trunk, keeping the
		// window gasket on SUVs and hatchbacks seated over the sill.
		float hood=step(hit.z,.0);
		float peak=station+across*.169;
		float arch=1.-smoothstep(.013,.319,abs(peak-1.702));
		float valley=1.-smoothstep(.011,.186,abs(peak-2.075));
		float stress=crash*corner*rail*ridge*under_glass;
		float flex=1.+.143*crash_flex;
		movement.y+=stress*(mix(.072,.132,hood)*arch*flex-.039*valley);
		// The transverse beam resists the impact below the lamps.
		float joint=(1.-smoothstep(.008,.137,abs(p.y-.617+across*.133)));
		movement.z+=sign(hit.z)*crash*weight*(joint*.05-.014);
		movement.y-=.034*joint*crash*weight;
		// Offset a lower clip and rotate the torn lip around the other
		// end. Low sections of the apron retain a little road clearance.
		float loose=crash*crash*(1.-smoothstep(.23,.48,p.y))*zone*corner;
		float tether=.56+.384*clamp(p.x,-1.,1.)*sign(hit.x+.01);
		loose*=tether;
		movement.y-=loose*(.089+.023*crash_flex);
		movement.z+=loose*sign(hit.z)*(.198+.051*crash_flex);
		movement.x+=loose*sign(hit.x+.01)*.045;
	} else if (crash>.0) {
		float sill=crash*(1.-smoothstep(.248,.536,p.y))*weight;
		movement.y-=.089*sill;
		movement.x+=sign(hit.x)*sill*.129;
	}
	return movement;
}

// Blend overlapping contacts with a soft maximum. Two adjacent hits
// should deepen a dent without summing two full hood displacements.
vec3 join_crush(vec3 a, vec3 b) {
	vec3 sum=a+b;
	vec3 aligned=step(vec3(.0),a*b);
	return sum-sign(sum)*min(abs(a),abs(b))*aligned*.815;
}

vec3 crush(vec3 v, bool sedan) {
	if (crush_a.w == 0.0) { return v; }
	vec3 p=chassis_point(v,sedan);
	vec3 change=crease(p,crush_a);
	if(crush_b.w>.0){change=join_crush(change,crease(p,crush_b));}
	if(crush_c.w>.0){change=join_crush(change,crease(p,crush_c));}
	change.y=max(change.y,min(.0,.094-p.y));
	change=clamp(change,vec3(-.226,-.146,-.366),vec3(.226,.163,.366));
	return v+(sedan?vec3(change.z/.94,change.y/.94,-change.x/1.065):change);
}

vec4 nearest_hit(vec3 p) {
	vec4 zone = crush_a;
	if (crush_b.w > 0.0 && distance(p,crush_b.xyz)<distance(p,zone.xyz)) { zone = crush_b; }
	if (crush_c.w > 0.0 && distance(p,crush_c.xyz)<distance(p,zone.xyz)) { zone = crush_c; }
	return zone;
}

// Anti-aliased, kinked radial cracks with short connections between spokes.
// The pattern stays fixed to the glass as the camera orbits and the car rolls.
float splinters(vec2 xy, float strength, float pixel) {
	float radius = max(0.0001,length(xy));
	float bearing = atan(xy.y,xy.x+0.0001);
	float wander = sin(radius*43.0+3.0*bearing)*0.19+sin(radius*112.0)*0.061;
	float phase = bearing*(17.0/TAU)+wander+sin(bearing*7.0)*0.22;
	float ray = abs(fract(phase+0.5)-0.5)*radius*(TAU/17.0);
	float fade = smoothstep(0.35,1.0,strength);
	float span = 0.16+0.53*fade+0.21*sin(floor(phase+0.5)*21.52);
	float edge = 1.0-smoothstep(span*0.42,span,radius);
	float ring = radius+0.013*sin(7.0*bearing)+0.005*sin(14.0*bearing);
	float bands = abs(fract(ring*16.0)-0.5)/16.0;
	float bridge = (1.0-smoothstep(0.035,0.24,radius))*smoothstep(-0.63,0.23,cos(phase*0.97+floor(ring*16.0)*5.3));
	float width = max(0.002,pixel*0.67);
	float cut = 1.0-smoothstep(0.001,0.001+width,ray);
	float cross_cut = 1.0-smoothstep(0.0,0.001+width,bands);
	float shard = max(cut*edge,cross_cut*bridge);
	return fade * max(1.0-smoothstep(0.018,0.045,radius),shard*min(1.0,0.013/width));
}
