// Orthographic projections from the actual streets, registered to the
// 23 m grid. Day and night occupy adjacent array layers per address.
// The main elevation has 384 pixels. Each return wall has 128.
uniform sampler2DArray shop_faces : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 deli_lot=vec4(0.);

vec3 counter_light(vec3 proxy,vec3 wall,vec3 n,vec2 centre,float id,
		float day,float supply,float hit,float blur){
	float facing=n.z;
	vec2 rel=wall.xz-centre;
	if(id>=.0){
		// The island deli occupies one face of a larger building. The
		// capture is relative to that shop's own wall and entrance normal.
		rel=wall.xz-deli_lot.xy;
		if(dot(n.xz,deli_lot.zw)<.99 || dot(rel,rel)>53.)return proxy;
		facing=1.;
		id=float(textureSize(shop_faces,0).z)/-2.;
	}
	float u=dot(rel,vec2(n.z,-n.x));
	float strength=(1.-smoothstep(4.59,4.8,abs(u)))*(1.-smoothstep(8.36,9.6,wall.y));
	strength*=1.-smoothstep(37.,82.,hit);
	if(strength<.001)return proxy;
	float panel=facing>.5?384.:128.;
	vec2 uv=vec2(.5+u/9.6,1.-wall.y/9.6);
	float side=facing<-.5?1.:step(.5,-n.x)*2.;
	vec2 base=facing>.5?vec2(.0):vec2(side*128.,384.);
	float pixel=1.+hit*blur*panel*.018;
	float level=min(4.25,log2(pixel));
	float guard=min(18.,exp2(ceil(level))*.58);
	vec2 texel=(base+clamp(uv*panel,vec2(guard),vec2(panel-guard)))/vec2(384.,512.);
	float layer=-2.*(id+1.);
	vec3 sunlit=textureLod(shop_faces,vec3(texel,layer),level).rgb;
	vec3 evening=textureLod(shop_faces,vec3(texel,layer+1.),level).rgb;
	float bright=smoothstep(.015,.74,day);
	// Match the low-light response on both linear and sRGB renderers.
	float peak=max(evening.x,max(evening.y,evening.z));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	float gain=.295*smoothstep(.58,.93,peak);
#else
	float gain=.82*smoothstep(.29,.84,peak);
#endif
	evening=mix(sunlit*art_color(vec3(.245,.274,.335)),evening*(1.+gain),supply);
	return mix(proxy,mix(evening,sunlit,bright),strength);
}
