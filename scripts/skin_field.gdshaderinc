// Cycles data tile. Use two oblique projections of the undeformed point.
// The offsets are stable per person and never depend on camera or time.
uniform sampler2D complexion_field : repeat_enable, filter_linear_mipmap_anisotropic;

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D vellus : repeat_enable, filter_linear_mipmap;
#endif

vec3 skin_field(vec3 p, float phase_seed) {
	vec2 origin=vec2(phase_seed,.49*phase_seed);
	vec2 front=vec2(p.x+.38*p.z,p.y-.46*p.z);
	vec2 side=vec2(p.z-.62*p.x,p.y+.32*p.x);
	vec3 a=texture(complexion_field,front*6.25+origin).rgb;
	vec3 b=texture(complexion_field,side*8.39+origin.yx+.39).rgb;
	vec3 field=vec3(a.r*.65+b.r*.35-.5,max(a.g,.59*b.g),a.b*.72+b.b*.55-.635);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Match the pore scale and local warmth across the neck, arms, hands
	// and face. The two projections follow the bind pose through a stride.
	vec2 tile=(front*.77+side*.23)*17.5+origin;
	float pixel=max(length(dFdx(tile)),length(dFdy(tile)));
	if(pixel<.064){
		vec3 fine=textureLod(vellus,tile,max(.0,log2(max(.0001,pixel)*1024.))).rgb-vec3(.07,.25,.5);
		field+=vec3(.57*fine.b,.094*fine.r,-.33*fine.r-.095*fine.g)*(1.-smoothstep(.014,.064,pixel));
	}
#endif
	return field;
}

vec3 skin_tint(vec3 field, float strength) {
	vec3 warm=field.r*vec3(.074,-.054,-.091);
	vec3 fleck=field.g*vec3(.29,.41,.47);
	return vec3(1.)+strength*(warm-fleck+.149*field.b);
}


#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
// Shared by the exposed head, arms and hands. Evaluate the sky and the
// same two shop windows in world space, including the turn into shade.
// Cavity and sleeve occlusion are applied locally by the caller.
vec3 skin_light(vec3 skin, vec3 n, vec3 eye, mat3 camera, float sun, out float reflectance) {
	float key=max(.0,dot(n,camera*normalize(vec3(-.82,.64,.51))));
	float reflected=max(.0,dot(n,camera*normalize(vec3(.79,.37,.17))));
	float top=max(.0,dot(n,camera[1]));
	float rim=1.-clamp(dot(n,eye),.0,1.);
	float night=1.-smoothstep(.03,.9,sun);
	float amber=max(.0,dot(n,camera*normalize(vec3(-.92,.35,-.31))));
	float sky=max(.0,dot(n,camera*normalize(vec3(.8,.39,-.22))));
	vec3 edge=vec3(1.,.445,.15)*amber*(.047+.28*night)
		+vec3(.147,.39,1.)*sky*(.019+.18*night);
	vec3 fill=vec3(1.,.767,.607)*(.224*reflected+.078*top);
	fill+=vec3(1.,.911,.831)*.489*key;
	fill*=.29+.71*sun;
	fill+=vec3(.354,.216,.133)*reflected*(1.-sun);
	fill+=vec3(1.,.83,.692)*((.074+.161*key+.168*reflected)*night+.044);
	reflectance=mix(.794,.932,key);
	return skin*fill+edge*rim*rim;
}
#endif

// Derive the micro relief from a height field on the moving surface.
// Fade subpixel creases before they alias along the silhouette.
vec3 apply_skin_relief(vec3 p, vec3 n, float relief) {
	vec3 dx=dFdx(p), dy=dFdy(p);
	vec3 u=cross(dy,n), v=cross(n,dx);
	float area=dot(dx,u);
	float close=1.-smoothstep(.00054,.0028,max(length(dx),length(dy)));
	vec3 bump=(u*dFdx(relief)+v*dFdy(relief))*sign(area)/max(1.e-11,abs(area));
	return normalize(n-clamp(bump*.000156,vec3(-.25),vec3(.25))*close);
}
