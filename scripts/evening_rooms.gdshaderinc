// The two elevations of each bay share a layer in night_floors.
// Constrain the taps of *both* mip levels to the correct 384 px half.
vec4 evening_pass(vec2 pos, float hand, float plane, float layer, float mip) {
	vec2 uv=vec2(mix(pos.x,1.-pos.x,hand),1.-pos.y);
	float border=exp2(ceil(mip))*(.5/384.);
	uv=clamp(uv,vec2(border),vec2(1.-border));
	uv.x=(uv.x+plane)*.5;
	return textureLod(night_floors,vec3(uv,layer),mip);
}

// One main work area per mill frontage. Nearby bays look into the
// control room or stores. Make the room address independent of power.
float workshop_bay(vec2 grid, float bays, float offset, float owner, float tenant) {
	float business=floor(owner*3.999);
	float window_id=floor(fract(owner*7.31)*max(1.,bays-2.))+1.;
	float row=floor(grid.y)+offset;
	if(row==1. && floor(grid.x)==window_id){return business;}
	if(business==3. && row==1. && tenant>.33){return 3.;}
	return fract(tenant*8.31+owner)<.37?2.:1.;
}

vec3 evening_room(vec2 start, vec2 drift, float tenant, float level, float pixel,
		bool mill, float shop, float width_m, float clock_s) {
	// The same eight floor plans and left/right orientation as suite_interior.
	// The mill's aisle and workbench elevations occupy layers 50–53.
	float hand=step(.5,fract(tenant*13.92));
	float layer=42.+(mill?8.+shop:floor(fract(tenant*7.723+level*.57)*8.));
	float mip=clamp(log2(max(1.,pixel*384.)),0.,6.);
	vec2 ray=drift*(mill?3.2:2.32)*(1.-smoothstep(.061,.21,pixel));
	vec4 hit=room_hit(start,ray);
	vec3 result;
	if(hit.w>=2.){
		float surface=(hit.w==2.?72.:73.)+(mill?2.:0.);
		result=window_layer(surface,hit.xz,pixel,hand).rgb;
		result*=hit.w==2.?.78:.53;
	}else{
		float side=step(.5,hit.w);
		// Unfold plain sections of the wall on the two returns. The neon
		// sign and the machinery should appear only against the rear.
		float return_u=mix(.024,.19,hit.z);
		float u=mix(hit.x,mix(return_u,1.-return_u,step(.5,hit.x)),side);
		result=evening_pass(vec2(u,hit.y),hand,0.,layer,mip).rgb;
		result*=1.-.36*side;
	}
	// Walk behind the workbench, in front of the machinery. Dim rooms
	// and the far skyline don't need the moving silhouette.
	if(mill && width_m>.0 && pixel<.045 && hit.z>.56) {
		float visibility=smoothstep(.56,.61,hit.z)*(1.-smoothstep(.019,.045,pixel));
		result=late_worker(result,start+ray*.56,tenant,width_m,clock_s,max(0.,mip-1.45),visibility);
	}
	float front=mill?.345:mix(.29,.48,fract(tenant*2.97));
	float inside=smoothstep(front,front+.026+pixel,hit.z);
	if(inside>.0) {
		vec4 object=evening_pass(start+ray*front,hand,1.,layer,mip);
		result=result*(1.-object.a*inside)+object.rgb*inside;
	}
	return result*(.67+.33*smoothstep(.01,.22,hit.z));
}
