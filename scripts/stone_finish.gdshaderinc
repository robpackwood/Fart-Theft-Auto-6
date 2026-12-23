// World measurements in metres. Keep these independent of the dimensions
// of the wall photograph so another storey never restarts the water paths.
uniform sampler2D runoff_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D kiln : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mineral_map : repeat_enable, filter_linear_mipmap_anisotropic;

// Reuse the derivatives of the undistorted wall even for chipped patches
// that cross the LOD boundary. Height changes are in metres.
vec3 stone_finish(vec3 paint, vec2 plane, vec2 dx, vec2 dy, vec2 lot,
		float age, float absorb, float runoff, float damp, float limestone,
		inout float height_m, inout float rough) {
	float pixel=max(length(dx),length(dy));
	float far_fade=1.-smoothstep(.073,.241,pixel);
	if(far_fade<.001)return paint;
	vec2 origin=fract(lot*vec2(.341,.562));
	vec2 a=vec2(.249,.193);
	vec2 b=vec2(.671,.58);
	vec3 flow=textureGrad(runoff_map,plane*a+origin,dx*a,dy*a).rgb;
	vec3 flake=textureGrad(runoff_map,plane*b+origin.yx,dx*b,dy*b).rgb;
	float mask=far_fade*age;
	float salt=mask*absorb*flow.g*(.52+.64*flake.r)*(1.-.72*damp);
	float chalk=mask*flake.b*(.16+.84*absorb);
	float soot=mask*(flow.r*.68+flake.r*.32)*(.12+.88*runoff);
	// Leaching leaves pale edges in the dry season. Fresh rain darkens
	// the exposed substrate first. Paint the mineral cast in the stain.
	paint*=1.-soot*mix(vec3(.34,.35,.32),vec3(.61,.54,.41),damp);
	paint=mix(paint,paint*.52+art_color(vec3(.49,.431,.357))*.36,chalk*.81);
	paint=mix(paint,art_color(vec3(.785,.751,.68)),clamp(salt*.29,.0,.41));
	rough+=salt*.17+chalk*.13-soot*damp*.29;
	float detail=1.-smoothstep(.0032,.028,pixel);
	if(detail>.001){
		vec2 coord=plane*2.68+origin;
		vec3 grains=textureGrad(mineral_map,coord,dx*2.68,dy*2.68).rgb;
		// A coarse, partly vitrified face with a much finer scatter of
		// quartz. Hard patches resist both damp and surface abrasion.
		vec2 cut=vec2(.672,1.027);
		vec3 fired=textureGrad(kiln,plane*cut+origin.yx,dx*cut,dy*cut).rgb;
		float baked=detail*absorb*(1.-.74*limestone);
		float quartz=fired.b-.655;
		float clay=fired.r-.487;
		float glassy=fired.g-.154;
		paint*=1.+baked*(vec3(.45,.611,.708)*clay-.27*glassy+.34*quartz);
		rough+=baked*(.19*quartz-.31*glassy);
		height_m+=baked*(.00106*quartz+.00049*clay-.00047*glassy);
		float grit=grains.r-.5;
		float pits=grains.g*(.46+absorb);
		float vein=(grains.b-.35)*limestone;
		float grain=detail*(.81+.44*age);
		paint*=1.+grain*(.393*grit-.47*pits+.16*vein);
		height_m+=grain*(.00069*grit-.00104*pits+.00035*vein-.00183*chalk);
		rough+=grain*(.23*grit+.18*pits-.081*vein);
	}
	return max(vec3(.0),paint);
}
