// A local 25 mm field from the same Blender skin used for the jump.
// Pack Z,Y,X in the volume so the long axis runs along a texture row.
uniform sampler3D pod_skin : filter_linear, repeat_disable;
uniform vec4 pod_pose[15];
uniform bool pod_present=false;

vec4 pod_intersect(vec3 o,vec3 r,vec3 arch,vec3 retreat){
	vec3 inv=mix(vec3(-1.),vec3(1.),greaterThanEqual(r,vec3(.0)))/max(vec3(.0001),abs(r));
	vec3 a=(vec3(-.59,-.86,-1.21)-o)*inv;
	vec3 b=(vec3(.59,.87,1.52)-o)*inv;
	vec3 entry=min(a,b),leave=max(a,b);
	float t=max(.012,max(entry.x,max(entry.y,entry.z)));
	float end_t=min(15.,min(leave.x,min(leave.y,leave.z)));
	if(end_t<=t)return vec4(.0);
	for(int i=0;i<19;i++){
		vec3 p=o+r*t;
		// Invert the stock bend with the three live centreline samples.
		vec3 ramp=clamp((vec3(p.z)-vec3(.079,.735,1.092)-vec3(.0,retreat.xy))/
			max(vec3(.154),vec3(.656,.357,.358)+retreat-vec3(.0,retreat.xy)),.0,1.);
		ramp.x*=.45+.55*ramp.x;
		vec3 weights=ramp-vec3(ramp.yz,.0);
		p.y-=dot(arch,weights);
		p.z-=dot(retreat,weights);
		vec3 uvw=p.zyx*40.+vec3(56.,18.,32.);
		vec3 near_cell=clamp(uvw,vec3(.5),vec3(127.5,47.5,63.5));
		vec4 sample_at=textureLod(pod_skin,near_cell/vec3(128.,48.,64.),.0);
		float gap=max(sample_at.r,length(uvw-near_cell)*.025);
		if(gap<.0215)return vec4(art_color(sample_at.gba),1.-smoothstep(.014,.0215,gap));
		t+=max(.016,gap*(p.z>.05?.664:.94)-.002);
		if(t>end_t)break;
	}
	return vec4(.0);
}

void pod_water(vec3 p,vec3 reflected,vec3 refracted,float day,float sun_height,
		inout vec3 sky,inout float surface,inout vec3 water){
	for(int i=0;i<3;i++){
		int k=i*5;
		vec4 base=pod_pose[k];
		vec3 delta=p-base.xyz;
		if(base.w<=.0 || dot(delta,delta)>196.)continue;
		vec4 right=pod_pose[k+1],up=pod_pose[k+2],back=pod_pose[k+3];
		mat3 frame=mat3(right.xyz,up.xyz,back.xyz);
		vec3 arch=vec3(right.w,up.w,back.w);
		vec3 retreat=pod_pose[k+4].xyz;
		vec3 o=delta*frame;
		if(delta.y<1.5 && reflected.y>.0 && dot(delta,reflected)<1.74){
			vec4 image=pod_intersect(o,reflected*frame,arch,retreat);
			float visible=image.w*base.w*(1.-smoothstep(6.,14.,length(delta)));
			sky=mix(sky,image.rgb*(.14+.85*day),visible);
			surface=max(surface,.83*visible);
		}
		if(delta.y> -1.5 && dot(delta,delta)<19.){
			vec4 image=pod_intersect(o,refracted*frame,arch,retreat);
			float optical=max(.0,delta.y)*1.17;
			vec3 penetrates=exp(-optical*vec3(.98,.41,.23));
			vec3 tint=(image.rgb*penetrates+art_color(vec3(.093,.33,.394))*(1.-penetrates))*(.21+.98*day);
			water=mix(water,tint,base.w*image.w*.84*exp(-optical*.35));
		}
		// Penumbra beneath a leaping body. The projected shadow drifts
		// farther away as the solar elevation decreases.
		if(sun_height>.04 && delta.y<.17){
			vec3 q=(delta-gas_sun.xyz*delta.y/max(.18,sun_height))*frame;
			q.z-=clamp(q.z,-.574,.717);
			float spread=.137-.165*delta.y;
			float shadow=exp(-dot(q,q)/spread)*base.w*day;
			water*=1.-shadow*.47;
		}
	}
}
