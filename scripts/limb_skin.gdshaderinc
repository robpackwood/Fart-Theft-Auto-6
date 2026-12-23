// All distances are measured on the unposed body. In particular the
// fine surface must slide under a rolled sleeve, not swim as the arm bends.
uniform sampler2D skin_grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D body_hair : filter_linear_mipmap_anisotropic, repeat_enable;

vec3 exposed_skin(vec3 point, vec3 rest, int region, float person, vec3 tone, inout vec3 n){
	vec3 field=skin_field(rest,person);
	tone*=skin_tint(field,.96);
	n=apply_skin_relief(point,n,field.b);
	bool arm=region==10;
	bool leg=region==19;
	float across=abs(rest.x);
	float v=arm?across:rest.y;
	float joint=1.-smoothstep(.006,.061,abs(v-(arm?.469:.444)));
	float pore_scale=1.-smoothstep(.0018,.0065,max(length(dFdx(point)),length(dFdy(point))));
	vec2 uv=vec2(rest.x+.57*rest.z,rest.y-.41*rest.z);
	if(arm)uv=vec2(rest.z+.56*(rest.y-1.285),v);
	if(leg)uv=vec2(across+.58*rest.z,v);
	float side=step(.0,rest.x);
	vec2 anchor=vec2(person+side*.382,.254*person+.65);
	vec4 fine=texture(skin_grain,uv*10.4+anchor);
	vec4 broad=texture(skin_grain,uv*2.64+anchor.yx);
	float near_skin=1.-smoothstep(.00036,.00157,max(length(dFdx(point)),length(dFdy(point))));
	vec3 fine_ridges=texture(skin_grain,uv*33.28+anchor.yx).rgb-.5;
	float specks=fine.a*(.18+.5*person);
	float tint=broad.b-.5;
	float oil=(fine.b-.5)*pore_scale+fine_ridges.b*near_skin*.77;
	vec2 slope=(fine.rg-.5)*.29*pore_scale+(broad.rg-.5)*.057+fine_ridges.rg*near_skin*.164;
	tone*=1.+oil*.139+tint*vec3(.067,.12,.16)-specks*vec3(.24,.38,.43);
	if(arm || leg){
		// The covered side of a limb is lighter. Warmth at the joint,
		// a cooler line along the forearm, and tiny hairs break up the tan.
		float outside=arm?smoothstep(-.067,.004,rest.z):smoothstep(.054,.137,across);
		float hand=arm?smoothstep(.681,.78,v):0.;
		float warm=joint*.86+hand*.44;
		tone*=vec3(1.047,1.018,.99)-vec3(.04,.084,.102)*warm;
		tone*=1.+.055*(1.-outside);
		float line=uv.x+.006*cos(v*28.+person*3.)+.0012*sin(v*118.+side*2.);
		float vein=1.-smoothstep(.0,.0043,abs(line+(arm?.051:-.131)));
		tone*=1.-vein*vec3(.069,.018,.019)*smoothstep(.11,.28,v)*(1.-hand);
		vec2 hair_uv=uv*vec2(11.36,7.21)+anchor;
		hair_uv.x+=.17*sin(v*17.1+person);
		vec3 down=texture(body_hair,hair_uv).rgb;
		float follicle=max(.0,.78*down.r+.44*down.g-.069);
		tone*=1.-follicle*outside*(1.-hand)*(.14+.27*person)*pore_scale;
		float fold=v-(arm?.461:.449)+.025*rest.z+.005*sin(uv.x*45.);
		float ripple=sin(fold*716.+tint*1.83)*exp(-fold*fold*8310.);
		float pleat=ripple*pore_scale*joint*(1.-outside);
		tone*=1.+.018*pleat;
		slope.y+=.031*pleat;
	}
	vec3 a=cross(dFdy(point),n), b=cross(n,dFdx(point));
	vec3 x=a*dFdx(uv.x)+b*dFdy(uv.x);
	vec3 y=a*dFdx(uv.y)+b*dFdy(uv.y);
	n=normalize(n+(x*slope.x+y*slope.y)*inversesqrt(max(1e-18,max(dot(x,x),dot(y,y)))));
	return tone;
}
