// World measurements in metres. Keep these independent of the dimensions
// of the wall photograph so another storey never restarts the water paths.
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D lime_runs : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D clay_skin : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_cut : repeat_enable, filter_linear_mipmap_anisotropic;
#endif
#include "res://scripts/building_layers.gdshaderinc"
#ifndef PACKED_BUILDING
uniform sampler2D runoff_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D kiln : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mineral_map : repeat_enable, filter_linear_mipmap_anisotropic;
#endif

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
	vec3 flow=building_grad(runoff_map,plane*a+origin,dx*a,dy*a).rgb;
	vec3 flake=building_grad(runoff_map,plane*b+origin.yx,dx*b,dy*b).rgb;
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
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Water paths extend down multiple storeys. Tie them to the same
	// origin and world plane on both distant and near building meshes.
	vec2 wall_scale=vec2(.167,.089);
	vec3 rain_trace=textureGrad(lime_runs,plane*wall_scale+origin,dx*wall_scale,dy*wall_scale).rgb;
	float rain_stain=(rain_trace.r-.493)*(.43+.57*runoff)*mask;
	float residue=rain_trace.g*absorb*mask*(1.-.87*damp);
	paint*=1.+mask*(rain_trace.b-.514)*vec3(.24,.225,.19);
	paint*=1.-rain_stain*vec3(.36,.38,.433)*(.74+.61*damp);
	paint=mix(paint,art_color(vec3(.677,.64,.58)),residue*.227);
	rough+=.084*residue-.144*rain_stain*damp;
#endif
	float detail=1.-smoothstep(.0032,.028,pixel);
	if(detail>.001){
		vec2 coord=plane*2.68+origin;
		vec3 grains=building_grad(mineral_map,coord,dx*2.68,dy*2.68).rgb;
		// A coarse, partly vitrified face with a much finer scatter of
		// quartz. Hard patches resist both damp and surface abrasion.
		vec2 cut=vec2(.672,1.027);
		vec3 fired=building_grad(kiln,plane*cut+origin.yx,dx*cut,dy*cut).rgb;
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
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		// The existing wall and mortar control the bond. Add physical
		// material variation without imposing another grid of joints.
		if(limestone<.41){
			vec2 size=vec2(1.174,1.63);
			vec3 clay_grain=textureGrad(clay_skin,plane*size+origin,dx*size,dy*size).rgb-vec3(.493,.156,.119);
			paint*=1.+baked*(clay_grain.r*vec3(.56,.438,.328)
				-clay_grain.g*vec3(.22,.34,.374)-.39*clay_grain.b);
			rough+=baked*(.139*clay_grain.b-.211*clay_grain.g);
			height_m+=baked*(.00096*clay_grain.r-.00129*clay_grain.b);
		}else{
			vec2 size=vec2(.713,1.409);
			vec3 cut_stone=textureGrad(stone_cut,plane*size+origin.yx,dx*size,dy*size).rgb-vec3(.505,.168,.50);
			float course=detail*(.36+.54*limestone);
			paint*=1.+course*(.218*cut_stone.r-.285*cut_stone.g+.11*cut_stone.b);
			height_m+=course*(.00065*cut_stone.r-.00133*cut_stone.g+.00026*cut_stone.b);
			rough+=course*(.123*cut_stone.g-.156*cut_stone.b);
		}
#endif
	}
	return max(vec3(.0),paint);
}
