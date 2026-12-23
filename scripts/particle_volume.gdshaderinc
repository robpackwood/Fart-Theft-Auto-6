// Integrals through 16 depth slices, baked in Cycles at 36 ages.
// R is opacity, G the illuminated depth and B curling fibres at the edge.
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D particle_volume : repeat_disable, filter_linear_mipmap;

vec2 parcel_uv(float frame,vec2 coord){
	return (vec2(mod(frame,6.),floor(frame/6.))+coord)/6.;
}

vec3 volume_at(vec2 coord,float elapsed){
	float frame=clamp(elapsed,.0,1.)*35.;
	float a=floor(frame);
	// Hold a full texel inside the current cell at the coarsest mip.
	// Texture gradients must never include the jump to the next row.
	vec2 cell=clamp(coord,vec2(.0625),vec2(.9375));
	float span=max(length(dFdx(coord)),length(dFdy(coord)));
	float lod=clamp(log2(max(1.,256.*span)),.0,4.);
	vec3 left=textureLod(particle_volume,parcel_uv(a,cell),lod).rgb;
	vec3 right=textureLod(particle_volume,parcel_uv(min(35.,a+1.),cell),lod).rgb;
	return mix(left,right,fract(frame))*(1.-smoothstep(.397,.488,length(coord-.5)));
}
#endif
