// 15 six-centimetre surface fields baked from the rotating fleet's Horizon
// meshes. One trilinear lookup returns distance plus the three finish tags.
uniform sampler3D vehicle_shapes : filter_linear, repeat_disable;
uniform sampler2D nearby_cars : filter_nearest, repeat_disable;
uniform bool traffic_ready=false;

vec3 into_car(vec4 q,vec3 v){
	return v+2.*cross(q.xyz,cross(q.xyz,v)+q.w*v);
}

vec4 chassis_field(vec3 p,vec2 base){
	vec3 uv=clamp(p/.06+vec3(24.,1.,48.),vec3(.501),vec3(47.499,35.499,95.499));
	uv.xy+=base;
	return textureLod(vehicle_shapes,uv/vec3(144.,180.,96.),0.);
}

vec3 reflected_vehicles(vec3 street,vec3 ray,vec3 world,float blur){
	vec3 closest=street;
	float best=19.;
	for(int i=0;i<8;i++){
		vec4 pose=texelFetch(nearby_cars,ivec2(i,0),0);
		if(pose.w<.5)break;
		vec3 delta=world-pose.xyz;
		vec3 offset=delta-vec3(.0,.88,.0);
		float along=-dot(offset,ray);
		if(along<.0||along>best+3.2||dot(offset,offset)-along*along>10.24)continue;
		vec4 orientation=texelFetch(nearby_cars,ivec2(i,1),0);
		vec4 size=texelFetch(nearby_cars,ivec2(i,4),0);
		vec3 o=into_car(orientation,delta);
		vec3 dir=into_car(orientation,ray);
		vec3 inv=mix(vec3(1.),vec3(-1.),lessThan(dir,vec3(.0)))/max(abs(dir),vec3(.00001));
		vec3 a=(vec3(-size.x,-.07,-size.z)-o)*inv;
		vec3 b=(size.xyz-o)*inv;
		vec3 lo=min(a,b),hi=max(a,b);
		float t=max(lo.x,max(lo.y,lo.z));
		float end_t=min(best,min(hi.x,min(hi.y,hi.z)));
		// Reject the host shell, including its mirrors, trim and cabin.
		if(t<.08||t>end_t)continue;
		float model=pose.w-1.;
		vec2 base=vec2(mod(model,3.)*48.,floor(model/3.)*36.);
		// Rays skimming the hood need room to reach the windshield.
		// Keep a minimum stride just below the diameter of a sheet.
		for(int j=0;j<28;j++){
			vec3 p=o+dir*t;
			vec4 sample_car=chassis_field(p,base);
			float d=sample_car.r;
			if(d<.052){
				vec4 paint=texelFetch(nearby_cars,ivec2(i,2),0);
				vec4 power=texelFetch(nearby_cars,ivec2(i,3),0);
				float light=p.x<.0?power.x:power.y;
				float brake=p.x<.0?power.z:power.w;
				float lens=sample_car.a*2.-1.;
				float head=smoothstep(.08,.86,lens)*light;
				float tail=smoothstep(.08,.86,-lens);
				float day=smoothstep(.02,.59,gas_sun.w);
				vec3 surface=sample_car.g*paint.rgb+vec3(sample_car.b);
				vec3 metal=art_color(surface)*(.26+.78*day);
				if(blur<.012){
					// On optical glass the surface is large enough to see the
					// sky roll across a windscreen and the sun on a hood.
					// Estimate the gradient ahead of the first crossing. On a
					// thin sheet, sampling both sides cancels the normal.
					vec3 e=vec3(.049,.0,.0);
					vec3 at=p-.076*dir;
					vec3 grad=vec3(chassis_field(at+e.xyy,base).r-chassis_field(at-e.xyy,base).r,
						chassis_field(at+e.yxy,base).r-chassis_field(at-e.yxy,base).r,
						chassis_field(at+e.yyx,base).r-chassis_field(at-e.yyx,base).r);
					vec3 normal=normalize(grad-dir*.009);
					vec3 reflected=reflect(dir,normal);
					float shine=pow(max(.0,dot(reflected,into_car(orientation,gas_sun.xyz))),32.);
					float glazing=(1.-smoothstep(.071,.385,sample_car.g))*smoothstep(.104,.183,sample_car.b);
					float upper=smoothstep(.43,.92,p.y/size.y);
					float sky=smoothstep(-.29,.84,reflected.y);
					vec3 light=vec3(.077,.126,.202)*sky;
					metal*=mix(.46,.95,smoothstep(-.18,.87,p.y))*(1.-.58*glazing);
					metal+=day*(light*(.12+.42*glazing+.164*upper)+vec3(.22)*shine);
					// Dark upper band inside the header, with a narrow bright return.
					float frame=smoothstep(.847,.94,p.y/size.y);
					metal*=1.-.61*frame*glazing;
				}
				metal+=head*vec3(.76,.88,1.)*(1.46-1.21*day);
				metal+=vec3(1.,.036,.009)*tail*(.095+brake*(.315-.27*day+paint.a*1.74));
				float opacity=size.w*(1.-smoothstep(11.,19.,t))*(1.-smoothstep(.023,.113,blur));
				best=t;
				closest=mix(street,metal,opacity);
				break;
			}
			t+=max(.062,d-.012);
			if(t>end_t)break;
		}
	}
	return closest;
}
