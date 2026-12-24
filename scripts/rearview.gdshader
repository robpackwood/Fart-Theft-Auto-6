shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/vehicle_reflection.gdshaderinc"

// Housing, convex glass, elastic and paper use one draw. Bend the
// hanging assembly about a fixed eye just beneath the mirror.
OBJECT_VALUE vec3 pendulum = vec3(0.);
varying flat int material;
varying vec3 rest;

void vertex(){
	material=int(UV.x+.5);
	rest=VERTEX;
	if(material>=2){
		vec3 pivot=vec3(0.,-.037,0.);
		vec3 a=cos(pendulum),b=sin(pendulum);
		mat3 spin=mat3(vec3(a.y,0.,-b.y),vec3(0.,1.,0.),vec3(b.y,0.,a.y));
		mat3 pitch=mat3(vec3(1.,0.,0.),vec3(0.,a.x,b.x),vec3(0.,-b.x,a.x));
		mat3 roll=mat3(vec3(a.z,b.z,0.),vec3(-b.z,a.z,0.),vec3(0.,0.,1.));
		mat3 twist=roll*pitch*spin;
		VERTEX=pivot+twist*(VERTEX-pivot);
		NORMAL=twist*NORMAL;
	}
}

float glass_edge(vec2 q, vec2 half_size, float r, float w){
	vec2 d=abs(q)-half_size+r;
	return 1.-smoothstep(-w,w,length(max(vec2(.0),d))+min(.0,max(d.x,d.y))-r);
}

void fragment(){
	vec3 body=art_color(COLOR.rgb);
	float lit=clamp(gas_sun.w,0.,1.);
	vec3 normal=normalize(NORMAL);
	if(material==1){
		// Cant the optical axis toward the driver. Project the rear
		// opening and head restraints in cabin space before sampling
		// the same city radiance used by the windshield and paint.
		mat3 world=mat3(MODEL_MATRIX);
		vec3 local=normalize(normal*mat3(VIEW_MATRIX)*world);
		local=normalize(local+vec3(-.33,-.128,0.));
		vec3 axis=normalize(world*local);
		vec3 ray=reflect(mat3(INV_VIEW_MATRIX)*-normalize(VIEW),axis);
		vec3 d=normalize(ray*world);
		vec2 hit=rest.xy+d.xy*(1.84/max(.26,d.z));
		vec2 upper=rest.xy+d.xy*(.67/max(.26,d.z));
		float edge=.012+min(.08,length(fwidth(hit)));
		float rear=glass_edge(hit+vec2(0.,.138),vec2(.68,.22),.115,edge);
		float side=glass_edge(vec2(abs(upper.x)-.951,upper.y+.113),vec2(.249,.242),.045,edge);
		float pane=max(rear,side)*smoothstep(-.03,.16,d.z);
		float rest_pad=glass_edge(vec2(abs(upper.x)-.434,upper.y+.064),vec2(.134,.13),.061,.031);
		vec3 city=avenue(ray,(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,.006);
		vec3 shade=art_color(vec3(.099,.118,.154))*(.65+.35*lit);
		float ceiling=smoothstep(.0,.4,d.y);
		vec3 interior=shade*(.6+ceiling*1.8+.57*abs(d.x));
		vec3 silver=mix(interior,city*vec3(.87,.93,1.),pane);
		silver=mix(silver,shade*.52,rest_pad);
		float edge_film=1.-glass_edge(rest.xy,vec2(.124,.029),.004,.0018);
		float haze=pow(1.-clamp(dot(normal,VIEW),.0,1.),4.);
		ALBEDO=shade*(1.+haze);
		EMISSION=silver*(.796-.57*edge_film)+art_color(vec3(.083,.104,.12))*(.47+lit);
		ROUGHNESS=.131;
		METALLIC=.43;
		SPECULAR=.26;
	}else{
		bool brass=material==3 && abs(rest.x)<.00168 && abs(rest.y+.077)<.00165;
		float sun=clamp(gas_sun.w,.0,1.);
		float grain=fract(31.7*fract(dot(floor(rest.xy*7390.),vec2(.306829,.17749))))-.5;
		float detail=1.-smoothstep(.00009,.00039,length(fwidth(rest.xy)));
		float paper=material==3 && !brass?1.:0.;
		float edge=1.-clamp(abs(dot(normal,VIEW)),.0,1.);
		ALBEDO=body*(1.+.145*grain*detail*paper);
		ROUGHNESS=brass?.285:material==0?.55:.76;
		METALLIC=brass?.781:material==0?.128:.0;
		SPECULAR=.33;
		EMISSION=body*(.079+.167*sun+.135*edge*paper);
	}
}
