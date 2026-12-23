// Distances are in metres. The nine Blender sections are grouped by
// construction, then jamb / head / sill. The X axis follows the opening.
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2DArray bay_profiles:repeat_enable,filter_linear_mipmap_anisotropic;
vec4 window_section(vec2 edge_m,vec2 pos,vec2 dx,vec2 dy,bool above,float family,
		bool arched,float range_m,float pixel){
	float fade=(1.-smoothstep(64.,166.,range_m))*(1.-smoothstep(.027,.107,pixel));
	float border=max(edge_m.x,edge_m.y);
	if(fade<=.0||border<-.112||border>.319)return vec4(0.);
	// Lintels cap both jambs. Turn the bottom profile over to put
	// its drainage bead on the outside of the sill.
	bool crosspiece=edge_m.y>edge_m.x || (edge_m.y>-.045 && edge_m.x<.142);
	if(!crosspiece&&edge_m.y>.09)return vec4(0.);
	float distance_m=crosspiece?edge_m.y:edge_m.x;
	float along_m=crosspiece?pos.x:pos.y;
	float layer=family*3.+(crosspiece?(above?1.:2.):0.);
	vec2 scale=vec2(1./2.048,1./.512);
	vec2 uv=vec2(along_m,distance_m+.16)*scale;
	vec2 gx=(crosspiece?dx:dx.yx)*scale;
	vec2 gy=(crosspiece?dy:dy.yx)*scale;
	vec4 band=textureGrad(bay_profiles,vec3(uv,layer),gx,gy);
	// Retain the radial stonework around arched mill windows.
	if(arched)fade*=1.-smoothstep(.028,.066,distance_m);
	if(crosspiece)fade*=1.-smoothstep(.14,.15+pixel,edge_m.x);
	return band*fade;
}

// Three slim glazing bars share the last layer. Only the closer views
// need this section, the original filtered line remains at long range.
vec4 sash_section(vec2 cell,vec2 size_m,vec2 pos,vec2 dx,vec2 dy,float family,
		float division,float pixel,float range_m){
	float fade=(1.-smoothstep(26.,74.,range_m))*(1.-smoothstep(.009,.036,pixel));
	if(fade<=.0)return vec4(0.);
	vec2 centre=cell-vec2(.5,family>1.5?.715:.604);
	if(division<.5)centre.x=1.;
	float mul_x=.033/.011;
	if(family<.5){
		float extra=abs(centre.x)-.18;
		if(abs(extra)<abs(centre.x)){
			centre.x=extra;
			mul_x=.033/.009;
		}
		if(abs(cell.y-.41)<abs(centre.y))centre.y=cell.y-.41;
	}
	vec2 bars=centre*vec2(mul_x,3.3);
	bool horizontal=abs(bars.x)>abs(bars.y);
	float d=horizontal?bars.y:bars.x;
	if(abs(d)>.05)return vec4(0.);
	// The capture contains 94 mm of empty space between neighbouring
	// strips. Fade before the pixel footprint can span two different bars.
	vec2 scale=vec2(1./2.048,(horizontal?3.3/size_m.y:mul_x/size_m.x)/.512);
	vec2 uv=vec2((horizontal?pos.x:pos.y)/2.048,(.096+.16*family+d)/.512);
	vec2 gx=(horizontal?dx:dx.yx)*scale;
	vec2 gy=(horizontal?dy:dy.yx)*scale;
	return textureGrad(bay_profiles,vec3(uv,9.),gx,gy)*fade;
}
#endif
