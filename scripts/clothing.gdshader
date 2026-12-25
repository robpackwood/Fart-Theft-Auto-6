shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/skin_field.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"

#define STREET_PATTERNS
#include "res://scripts/fibres.gdshaderinc"
#include "res://scripts/limb_skin.gdshaderinc"
uniform sampler2D hands_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D graphics : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int transfer_id = -1;
uniform vec4 jacket : source_color;
#include "res://scripts/festival_aprons.gdshaderinc"
uniform vec4 complexion : source_color;
uniform bool groom = false;

uniform float grimace = 0.0;
uniform float injury = 0.0;
uniform float shock = 0.0;
uniform float hat_flight = 0.0;
uniform float blink_phase = 0.0;
uniform bool freight_worker = false;
uniform bool raincoat = false;
uniform bool office_badge = false;
uniform bool visitor_badge = false;
uniform bool garden_badge = false;
uniform bool air_uniform = false;
uniform bool quiet_park_uniform = false;
uniform bool tracksuit = false;
uniform bool seaside = false;
uniform int outfit = 0;
uniform int wardrobe = 0;
// Shared with Cut in citizen_tailor.gd. A uniform keeps the same
// material and draw call for the fabric, trim and exposed forearms.
uniform int pattern = 0;
#ifdef GAS_CUT
// citizen_rig.gd supplies a fixed cut on Metal. Unused branches then
// disappear before the driver builds the fragment pipeline.
#define pattern GAS_CUT
#endif
const int VARSITY=0;
const int SPORT=1;
const int FLANNEL=2;
const int BLAZER=3;
const int SWEATSHIRT=4;
const int TEE=5;
const int SHELL=6;
const int BEACH=7;
const int DUTY=8;
const int FREIGHT=9;
uniform float wetness = 0.0;
#include "res://scripts/cotton.gdshaderinc"
OBJECT_VALUE vec4 hem_drag = vec4(0.);
varying vec3 local_world;
varying vec3 facing;

void vertex() {
	local_world = vec3(UV.x, UV2.x, UV.y);
	// Keep the jacket opening, pocket welt, studs and lining together.
	// Exclude trouser cloth, skin and duty belts from the free hem.
	int piece=int(UV2.y+.5)-3;
	bool panel=piece==18 || piece==5 || (piece>=12 && piece<=16);
	if(panel && UV2.x<1.176 && abs(UV.x)<.26 && pattern!=DUTY){
		float free_edge=1.-smoothstep(.776,1.176,UV2.x);
		vec2 ray=normalize(UV+vec2(.00001));
		vec2 stations=cloth_offset(ray);
		float active_ring=1.-smoothstep(5.1,6.,length(MODELVIEW_MATRIX[3].xyz));
		float lift=mix(max(-.004,dot(hem_drag.xz,ray)),
			mix(stations.x,stations.y,smoothstep(.866,1.043,UV2.x)),active_ring);
		float ripple=sin(63.*UV2.x+4.7*ray.x+ray.y);
		vec2 sway=ray*(lift+hem_drag.y*.17*ripple)+vec2(-ray.y,ray.x)*hem_drag.w;
		float height=.65*hem_drag.y+ray.x*hem_drag.w+.36*abs(lift);
		VERTEX+=vec3(sway.y,height,-sway.x)*(.71*free_edge/length(MODEL_MATRIX[0].xyz));
		NORMAL=normalize(NORMAL+vec3(.0,free_edge*(lift*4.+ripple*hem_drag.y*7.),.0));
	}
	if (UV2.y < 1.5) {
		local_world = VERTEX;
		if (hat_flight > 0.0 && hat_flight < 1.0) {
			float arc = 4.0 * hat_flight * (1.0 - hat_flight);
			float angle = TAU * hat_flight;
			mat2 twist = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
			VERTEX.xy = twist * (VERTEX.xy - vec2(0.0, 0.29));
			VERTEX.xy += vec2(0.24 * sin(angle), 0.29 + 1.19 * arc);
			NORMAL.xy = twist * NORMAL.xy;
		}
	}
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

#include "res://scripts/cartoon_light.gdshaderinc"

// Convert millimetres of puckering into a perturbation of the skinned
// normal. Derivatives follow the cloth through elbow and knee bends.
// Width of the wrinkle, seam and yarn are filtered independently.
vec3 fabric_relief(vec3 point, vec3 n, float h,vec2 panel,vec2 slope) {
	vec3 tangent = cross(dFdy(point), n);
	vec3 bitangent = cross(n, dFdx(point));
	float area = dot(dFdx(point), tangent);
	float along=dFdx(h)+dot(slope,dFdx(panel));
	float across=dFdy(h)+dot(slope,dFdy(panel));
	vec3 change=(along*tangent+across*bitangent)*sign(area)/max(abs(area),1.e-8);
	return normalize(n-change*min(1.,.54/max(.001,length(change))));
}

// Caps and shoes supply only a local height field.
vec3 fabric_relief(vec3 point,vec3 n,float h) {
	return fabric_relief(point,n,h,vec2(0.),vec2(0.));
}

#include "res://scripts/citizen_footwear.gdshaderinc"
#include "res://scripts/citizen_legwear.gdshaderinc"
#include "res://scripts/air_uniform.gdshaderinc"
#include "res://scripts/citizen_headwear.gdshaderinc"
#include "res://scripts/citizen_resort.gdshaderinc"

// Keep the pass in front of the lapels, with the hanging card well
// inside the opening of both the fitted blazer and the baseball jacket.
vec3 office_pass(vec3 p,vec3 surface,float front,float close,inout float metal){
	vec2 q=vec2(p.x,p.y-1.173);
	float cord=abs(abs(q.x)-(q.y-.04)*.462);
	float strap=(1.-smoothstep(.004,.007,cord))*smoothstep(.034,.048,q.y)*(1.-smoothstep(.183,.215,q.y));
	vec2 radius=abs(q)-vec2(.027,.034);
	float d=length(max(radius,vec2(.0)))+min(max(radius.x,radius.y),.0);
	float card=1.-smoothstep(.003,.005,d);
	vec3 ink=visitor_badge?art_color(vec3(.593,.225,.116)):art_color(vec3(.079,.283,.404));
	vec3 paper=art_color(vec3(.91,.885,.819));
	vec3 print_color=mix(paper,ink,max(step(.017,q.y),smoothstep(.001,.003,d)));
	float portrait=uniform_panel(q+vec2(.013,.004),vec2(.011,.014));
	float head=1.-smoothstep(.004,.0065,length(q+vec2(.013,.0)));
	float shoulder=1.-smoothstep(.008,.011,length(q+vec2(.013,.017)));
	float code=uniform_panel(q+vec2(.0,.025),vec2(.023,.003));
	float dark=portrait*(.39+.46*max(head,shoulder));
	float lines=uniform_panel(q-vec2(.012,-.004),vec2(.01,.012))*step(.56,fract(q.y*193.));
	print_color=mix(print_color,ink,max(dark,max(lines*.76,code*step(.36,fract(q.x*391.)))));
	float clasp=uniform_panel(q-vec2(.0,.041),vec2(.006,.007));
	float mask=front*close;
	vec3 item=mix(surface,ink,strap*mask);
	item=mix(item,print_color,card*mask);
	metal=max(metal,.79*clasp*mask);
	return mix(item,paper*.76,clasp*mask);
}

void fragment() {
	if (abs(UV2.y-24.) < .3) {
		// The painted hand and forearm share a continuous pore field
		// across their join. Unmapped wrist vertices have a zero mask.
		vec3 relief=texture(hands_map,COLOR.rg).rgb/art_color(vec3(.8484,.6316,.5216));
		float mapped=COLOR.a;
		float end=smoothstep(.69,.759,abs(local_world.x));
		vec3 tone=complexion.rgb*(.998-.032*end);
		vec3 skin=exposed_skin(VERTEX,local_world,10,blink_phase,tone,NORMAL);
		vec3 pigment=COLOR.b*mix(vec3(1.),relief,.82);
		ALBEDO=skin*mix(vec3(1.),pigment,mapped);
		ROUGHNESS=.58-.19*wetness;
	} else if (UV2.y < 1.5) {
		vec2 finish;
		ALBEDO=headwear(local_world,VERTEX,UV2,int(UV.x+.5),NORMAL,finish);
		ROUGHNESS=finish.x;
		METALLIC=finish.y;
	} else if(abs(UV2.y-4.)<.1 || (UV2.y>24.5 && UV2.y<28.5)){
		vec2 finish;
		ALBEDO=footwear(local_world,VERTEX,int(UV2.y+.5)-3,COLOR.rg,NORMAL,finish);
		ROUGHNESS=finish.x;
		METALLIC=finish.y;
	} else {
		float height = local_world.y;
		vec3 fabric = textile(local_world);
		int detail = int(UV2.y+0.5)-3;
		bool arm_panel = detail == 6;
		bool jacket_panel = detail == 18;
		bool woven = detail==0 || jacket_panel || arm_panel;
		// Changing outfits swaps the cut shader along with the mesh.
		// Elide resort and duty embroidery on all other Metal pipelines.
#ifdef GAS_CUT
		bool beach_cut = pattern==BEACH;
#else
		bool beach_cut = seaside || pattern==BEACH;
#endif
		bool light_shirt = pattern==TEE || beach_cut;
		float center = abs(local_world.x);
		float width = max(length(dFdx(local_world)), length(dFdy(local_world)));
		float close_detail = 1.0 - smoothstep(0.013, 0.032, width);
		float distance_to_fold = arm_panel ? min(abs(center-0.465),abs(center-0.664)) :
			min(abs(height-0.944),min(abs(height-0.44),abs(height-0.16)));
		float bunch = (1.0-smoothstep(0.012,arm_panel?0.118:0.156,distance_to_fold))*close_detail;
		float cross_panel = arm_panel ? height-1.3 : local_world.x;
		float along_panel = arm_panel ? center : height;
		// The entire bolt is in bind space, including the slant of the
		// leg seam. Preserve the slope direction through a moving elbow.
		vec2 panel=vec2(cross_panel+.61*local_world.z,along_panel-.22*cross_panel);
		panel.x+=.13*float(pattern)+blink_phase;
		// Switch in the unstressed gap between knee and waistband.
		float layer=arm_panel?0.:(height<.692?1.:2.);
		vec4 washed=texture(fold_field,vec3(panel/vec2(.492,.421),layer));
		float strength_fold=light_shirt || pattern==BLAZER || pattern==DUTY?.65:.88;
		float tension=strength_fold*bunch*smoothstep(.111,.174,height);
		vec2 slope=(washed.rg-.5)*tension;
		float folds=(washed.b-.5)*tension*2.24;
		float wrinkle=folds*.116;
		float needle = smoothstep(0.24,0.47,fract(height*131.0));
		float knee = 1.0 - smoothstep(0.025, 0.16, abs(height - 0.43));
		float seam_height = 0.0;
		bool pants=detail==0 || detail==CARGO || detail==FLAP;
		vec3 body=vec3(0.);
		if(pants)body=legwear(local_world,detail,knee,fabric.x,close_detail,seam_height);
		float coat = jacket_panel || arm_panel || detail==11 || detail==16 ? 1.0 : 0.;
		bool outer=coat>.5 || detail==12 || detail==15;
		float piping = (1.0 - smoothstep(0.004, 0.011, center)) * step(0.0,local_world.z);
		float weave_cell = sin(local_world.x * 260.0 + local_world.z * 235.0) * sin(height * 302.0);
		float weave_detail = (1.0 - smoothstep(0.003, 0.008, width)) * weave_cell * 0.014;
		vec3 cloth = jacket.rgb * (1.0 + weave_detail - piping * 0.38);
		vec3 ivory = art_color(vec3(.95,.908,.815));
		vec3 ink = art_color(vec3(.08,.098,.127));
		float sleeve_arc=.0;
		if((arm_panel || detail==11) && (pattern==FLANNEL || pattern==BLAZER)) {
			float axis=1.356-center*.115;
			sleeve_arc=atan(local_world.z+.012+center*.034,height-axis)*.064;
		}
		if (pattern==FLANNEL && outer) {
			// The same sett wraps the sleeves and chest. Both the broad
			// bands and the pinstripe disappear into the weave at a distance.
			bool sleeve=arm_panel || detail==11;
			vec2 warp=sleeve?vec2(sleeve_arc+.028,1.575-center):local_world.xy;
			if(detail==17 || detail==15)warp=mat2(vec2(.707,.707),vec2(-.707,.707))*warp;
			float pitch=outfit==0?78.:(outfit==1?115.:93.);
			cloth=flannel_dye(cloth,ink,ivory,warp,pitch,blink_phase,close_detail);
		} else if (pattern==BLAZER && outer) {
			float light = outfit==2?.46:.27;
			vec3 twill = mix(ink,jacket.rgb,light);
			float chalk = smoothstep(.89,.998,cos((arm_panel?sleeve_arc:local_world.x)*394.));
			cloth = twill*(1.+chalk*close_detail*(outfit==1?.19:.043));
		} else if ((pattern==SWEATSHIRT || light_shirt) && outer) {
			float cotton = .83+weave_detail;
			cloth=mix(jacket.rgb,ivory,.053)*cotton;
			if(pattern==TEE && blink_phase>.695) {
				// Raglan seams run diagonally from the neck to the axilla.
				float border=.064+.706*(1.396-height);
				float joint=1.-smoothstep(.001,.004,abs(center-border));
				float panel=arm_panel?1.:smoothstep(border-.002,border+.002,center);
				vec3 sleeve=mix(ink,jacket.rgb,.18);
				float tape=1.-smoothstep(.001,.004,abs(abs(center-.341)-.009));
				if(arm_panel)sleeve=mix(sleeve,ivory,tape*.64);
				cloth=mix(cloth,sleeve,panel);
				if(jacket_panel)cloth*=1.-.31*joint;
			}else if (pattern==TEE && outfit==1) {
				float across=arm_panel?1.544-center:height;
				float line=1.-smoothstep(.004,.006,abs(mod(across,.035)-.017));
				float chest=transfer_id<0?.0:smoothstep(.035,.096,local_world.z)*(1.-smoothstep(.094,.135,abs(height-1.151)));
				cloth = mix(cloth,ivory,line*(1.-chest)*.55*step(across,1.311));
			}
		}
		float zipper = piping * smoothstep(0.40, 0.72, sin(height * 330.0)) * 0.17;
		if (pattern==SPORT) cloth += art_color(vec3(0.31, 0.28, 0.24)) * zipper;
		// Keep small garment details on the torso and fade them at a distance.
		float front = smoothstep(0.019, 0.066, local_world.z);
		float slant = center - 0.11 - (height-0.985)*0.38;
		float opening_edge = smoothstep(0.919,0.926,height)*(1.0-smoothstep(1.044,1.05,height))*front;
		float welt = (1.0-smoothstep(0.009,0.015,abs(slant)))*opening_edge;
		float inner_welt = (1.0-smoothstep(0.002,0.006,abs(slant+0.005)))*opening_edge;
		bool pockets = pattern==VARSITY || pattern==SPORT || pattern==SHELL;
		// A rear yoke and topstitching give street clothes structure from the chase camera.
		float back = smoothstep(0.066, 0.124, -local_world.z);
		float torso = 1.0 - smoothstep(0.175, 0.251, center);
		float yoke_height = 1.277 + center * (pattern==FLANNEL ? -0.19 : -0.074);
		float yoke_distance = abs(height - yoke_height);
		float yoke = (1.0 - smoothstep(0.0015, 0.005, yoke_distance)) * back * torso;
		float stitches = smoothstep(0.15, 0.32, abs(fract(local_world.x * 141.0) - 0.5));
		float topstitch = (1.0 - smoothstep(.0005, .002, abs(yoke_distance - .004)))
			* back * torso * stitches * close_detail;
		float shoulder_panel = smoothstep(0.0, 0.04, height - yoke_height) * back * torso;
		if (outer && !raincoat && !freight_worker) {
			if(pattern==BLAZER){
				float vent=smoothstep(.872,.938,height)*(1.-smoothstep(.956,1.016,height));
				float split=1.-smoothstep(.001,.003+vent*.003,center);
				cloth*=1.-back*split*.34;
			}else if(!light_shirt && pattern!=SWEATSHIRT){
				cloth*=1.-yoke*.32+shoulder_panel*(outfit==1?.11:.046);
				cloth+=mix(jacket.rgb,art_color(vec3(.30,.23,.15)),.46)*topstitch*.21;
			}

			float sleeve = arm_panel?1.:.0;
			if (pattern == VARSITY) {
				// Letter jacket with contrast sleeves, snap fasteners and ribbing.
				float stripe_pair = 1.0 - smoothstep(0.008, 0.015, abs(abs(center - 0.345) - 0.026));
				vec3 contrast=outfit==2?mix(ink,jacket.rgb,.11):ivory;
				vec3 braid=outfit==2?ivory:jacket.rgb;
				cloth=mix(cloth,mix(contrast,braid,stripe_pair),sleeve);
				float waistband = 1.0 - smoothstep(0.868, 0.88, height);
				cloth = mix(cloth, jacket.rgb * 0.49, waistband);
			} else if (pattern==SPORT) {
				// Colour-blocked windbreaker, with the chevron continuing round the back.
				float v = height - center * 0.36 - 1.13;
				if(outfit==1)v=height-1.126+local_world.x*.44;
				if(outfit==2)v=height-1.29+center*.21;
				vec3 trim = mix(jacket.rgb, ivory, 0.76);
				float racing = 1.0 - smoothstep(0.021, 0.031, abs(v));
				if(outfit==3)racing=1.-smoothstep(.004,.008,abs(abs(v)-.015));
				cloth = mix(cloth, trim, max(racing * torso, sleeve * 0.31));
				cloth *= 1.0 - 0.30 * smoothstep(0.023, 0.043, v);
			} else if (pattern==BLAZER || pattern==FLANNEL) {
				float gap=pattern==BLAZER?clamp((height-.993)*.223,.003,.069):
					.038+.025*smoothstep(1.08,1.286,height);
				float under=1.-smoothstep(gap-.003,gap+.002,center);
				if(pattern==BLAZER)under*=smoothstep(.996,1.024,height);
				float lip=(1.-smoothstep(.0,.012,abs(center-gap)))*smoothstep(.98,1.033,height);
				vec3 tee=mix(ivory,art_color(vec3(.688,.726,.76)),outfit==0?.59:.08);
				cloth=mix(cloth,tee,under*front);
				cloth*=1.-.36*lip*front;
			} else if (pattern==TEE && outfit!=1 && transfer_id<0) {
				// Offset chest pocket with mitred lower corners.
				vec2 patch=vec2(local_world.x-.088,height-1.187);
				float d=max(abs(patch.x)*.945,max(-patch.y+.54*max(0.,abs(patch.x)-.022),patch.y));
				float edge=1.-smoothstep(.0006,.003,abs(.047-d));
				float mouth=1.-smoothstep(.004,.009,abs(patch.y-.037));
				float mask=(1.-smoothstep(.046,.049,d))*front;
				cloth*=1.-mask*(.111+.25*edge+.18*mouth);
			}
		}
		// Large back prints on team jackets and smaller embroidered
		// crests on their chests. Keep screen prints under drawstrings.
		if(transfer_id>=0 && jacket_panel && !groom && !freight_worker && !raincoat && !office_badge && !quiet_park_uniform && !garden_badge){
			bool back_print=local_world.z<0.;
			bool team=pattern==VARSITY || pattern==SPORT;
			bool full=pattern==TEE || pattern==SWEATSHIRT || (team && back_print);
			if((team || full) && (stall==0 || back_print) && !(pattern==TEE && back_print && (transfer_id%2)==1)){
				bool hoodie=pattern==SWEATSHIRT && !back_print;
				float span=hoodie?.218:(full?.298:.091);
				float at=hoodie?1.186:1.151;
				vec2 q=vec2(local_world.x*(back_print?-1.:1.),at-height);
				if(!full)q+=vec2(-.092,.071);
				q.x+=.0016*folds;
				q.y+=.0019*folds+.0012*fabric.x;
				q=q/span+.5;
				vec2 tile=vec2(float(transfer_id%4),float(transfer_id/4));
				vec4 logo=texture(graphics,(tile+clamp(q,.017,.983))/vec2(4.,3.));
				float mask=1.-smoothstep(.457,.49,max(abs(q.x-.5),abs(q.y-.5)));
				mask*=smoothstep(.025,.073,abs(local_world.z));
				float wear=clamp(.95+.16*fabric.y-.29*washed.a*bunch,.46,1.);
				cloth=mix(cloth,logo.rgb,logo.a*mask*wear);
			}
		}

		float tape_mask = 0.0;
		if (raincoat && !beach_cut && outer) {
			vec3 shell=mix(jacket.rgb,art_color(vec3(.98,.667,.084)),outfit==0?.78:.12);
			vec3 lining=ink*.52+shell*.06;
			float piece=arm_panel?.31-center:height-1.276+center*.146;
			float trim=1.-smoothstep(.001,.005,abs(piece+.014));
			float hood=smoothstep(-.002,.003,piece);
			float storm_flap=1.-smoothstep(.001,.004,abs(center-.024));
			cloth=mix(shell,lining,hood)*(.91+weave_detail*.19-.13*storm_flap*front);
			if(arm_panel || jacket_panel){
				tape_mask=trim*close_detail;
				cloth=mix(cloth,ivory*.82,tape_mask*.76);
			}
			if(jacket_panel){
				// Welded chest pocket with a loop at the upper stop.
				vec2 line=vec2(local_world.x-.107-(height-1.195)*.072,height-1.185);
				float slot=(1.-smoothstep(.005,.009,abs(line.x)))*(1.-smoothstep(.047,.052,abs(line.y)))*front;
				cloth=mix(cloth,lining,slot);
				float toggle=1.-smoothstep(.81,1.,length((line-vec2(.002,.039))/vec2(.004,.014)));
				cloth=mix(cloth,ivory,front*toggle*.85);
				seam_height+=(slot*.001+toggle*.002)*front;
			}
		}
		if(pattern==FREIGHT && outer) {
			vec3 canvas=mix(art_color(vec3(.132,.191,.245)),jacket.rgb,.17);
			vec3 hi_vis=blink_phase>.63?art_color(vec3(.794,.866,.19)):art_color(vec3(.972,.388,.053));
			vec3 tape=art_color(vec3(.817,.84,.808));
			if(jacket_panel){
				float opening=height-1.217-center*2.149;
				float neck=1.-smoothstep(-.002,.004,opening);
				float vest=(1.-smoothstep(.157,.172,center)*smoothstep(1.136,1.28,height))*
					mix(1.-smoothstep(1.358,1.406,height),neck,front);
				float belt=1.-smoothstep(.015,.019,abs(height-.996));
				float strap=1.-smoothstep(.014,.017,abs(center-.116));
				float darts=1.-smoothstep(.001,.003,abs(abs(center-.116)-.021));
				float seal=1.-smoothstep(.001,.004,abs(height-.844));
				float trim=1.-smoothstep(.002,.005,abs(center-.01));
				tape_mask=max(belt,strap)*vest*(1.-piping);
				cloth=mix(canvas,hi_vis,vest);
				cloth=mix(cloth,tape,tape_mask);
				cloth*=1.-.34*seal-.16*darts*vest-.36*trim*front*neck;
				float zip=(1.-smoothstep(.002,.006,center))*front;
				cloth=mix(cloth,ink,zip*(.737+.236*sin(height*496.)));
				vec2 pocket=vec2(local_world.x+.065,height-1.142);
				float amount=uniform_panel(pocket,vec2(.038,.048));
				cloth=mix(cloth,canvas,amount*front);
			}else if(arm_panel){
				float edge=abs(center-.591);
				tape_mask=1.-smoothstep(.013,.016,edge);
				float band=1.-smoothstep(.023,.026,edge);
				float elbow=1.-smoothstep(.052,.081,abs(center-.465));
				cloth=mix(canvas*(1.-.24*elbow),hi_vis,band);
				cloth=mix(cloth,tape,tape_mask);
			}else if(detail==12){
				cloth=canvas*.64;
			}else if(detail==16 || detail==15){
				float border=1.-smoothstep(.001,.003,abs(abs(center-.081)-.045));
				cloth=hi_vis*(.81-.16*border);
				if(height>1.){
					vec2 patch=vec2(local_world.x+.065,height-1.141);
					float stamp=city_letters(patch/.023);
					cloth=mix(canvas,ivory,stamp);
				}
			}
		}
		if (quiet_park_uniform && outer) {
			float vest = torso * smoothstep(0.79, 0.84, height) * (1.0 - smoothstep(1.29, 1.39, height));
			vec3 canvas = mix(art_color(vec3(0.13, 0.32, 0.22)), jacket.rgb, 0.27);
			vec3 thread = art_color(vec3(0.77, 0.68, 0.43));
			cloth = mix(cloth, canvas * (0.93 + weave_detail - yoke * 0.23), vest);
			float binding = (1.0 - smoothstep(0.004, 0.014, abs(center - 0.172))) * vest;
			cloth = mix(cloth, thread, binding * 0.62);
			vec2 crest = vec2(local_world.x, height - 1.105);
			float shield = 1.0 - smoothstep(0.089, 0.099, length(crest * vec2(1.0, 0.91)));
			float border = smoothstep(0.075, 0.087, length(crest * vec2(1.0, 0.91)));
			float speaker_box = 1.0 - smoothstep(0.020, 0.025, max(abs(crest.x + 0.025), abs(crest.y)));
			float speaker_cone = step(-0.024, crest.x) * (1.0 - step(0.023, crest.x))
				* (1.0 - smoothstep(0.015, 0.022, abs(crest.y) - crest.x * 0.62));
			float slash = (1.0 - smoothstep(0.004, 0.010, abs(crest.y - crest.x)))
				* (1.0 - smoothstep(0.046, 0.061, abs(crest.x)));
			vec3 badge = mix(art_color(vec3(0.045, 0.11, 0.082)), thread, max(border, max(speaker_box, speaker_cone)));
			badge = mix(badge, art_color(vec3(0.83, 0.33, 0.13)), slash);
			cloth = mix(cloth, badge, shield * back);
			vec2 nameplate = abs(vec2(local_world.x - 0.10, height - 1.151));
			float plate = (1.0 - smoothstep(0.81, 1.0, max(nameplate.x / 0.051, nameplate.y / 0.021))) * front;
			float engraving = (1.0 - smoothstep(0.002, 0.006, nameplate.y)) * (1.0 - smoothstep(0.032, 0.040, nameplate.x));
			cloth = mix(cloth, mix(thread, canvas, engraving * 0.67), plate);
		}
		if (garden_badge && outer) {
			vec2 badge_at = vec2(local_world.x - 0.105, height - 1.152);
			float badge_radius = length(badge_at);
			float patch = (1.0 - smoothstep(0.038, 0.046, badge_radius)) * front * close_detail;
			float stitched_edge = smoothstep(0.030, 0.037, badge_radius);
			float stem = (1.0 - smoothstep(0.002, 0.005, abs(badge_at.x)))
				* step(-0.025, badge_at.y) * step(badge_at.y, 0.014);
			float leaf = 1.0 - smoothstep(0.72, 1.0, length((badge_at - vec2(0.010, 0.010)) / vec2(0.013, 0.007)));
			vec3 garden_ink = mix(art_color(vec3(0.10, 0.22, 0.12)), art_color(vec3(0.71, 0.65, 0.40)), max(stitched_edge, max(stem, leaf)));
			cloth = mix(cloth, garden_ink * (0.88 + weave_detail * 0.42), patch);
		}
		if (tracksuit) {
			vec3 knit = jacket.rgb * vec3(1.30, 0.93, 1.43);
			vec3 trim = art_color(vec3(0.80, 0.71, 0.54));
			// Pairs of stripes wrap the outward-facing parts of the sleeves and legs.
			float sleeve = smoothstep(0.125, 0.185, center) * smoothstep(0.77, 0.88, height)
				* (1.0 - smoothstep(1.32, 1.38, height));
			float leg = smoothstep(0.056, 0.102, center) * smoothstep(0.11, 0.15, height)
				* (1.0 - smoothstep(0.68, 0.76, height));
			float sleeve_line = abs(abs(local_world.z) - 0.046);
			float leg_line = abs(abs(local_world.z - 0.02) - 0.039);
			float feather = clamp(width * 0.35, 0.002, 0.012);
			float sleeve_trim = sleeve * (1.0 - smoothstep(0.012, 0.014 + feather, sleeve_line));
			float leg_trim = leg * (1.0 - smoothstep(0.011, 0.013 + feather, leg_line));
			float shell_fold = sin(height * 41.0 + center * 24.0 + local_world.z * 12.0);
			cloth = knit * (0.86 + weave_detail + shell_fold * 0.055 - yoke * 0.12);
			cloth = mix(cloth, trim * (0.86 + weave_detail * 0.6), sleeve_trim * 0.92);
			float collar_height = 1.343 - center * 0.28 - front * 0.030;
			float collar = (1.0 - smoothstep(0.017, 0.030, abs(height - collar_height)))
				* (1.0 - smoothstep(0.105, 0.157, center));
			float waistband = smoothstep(0.746, 0.768, height) * (1.0 - smoothstep(0.790, 0.806, height)) * torso;
			float rib_phase = local_world.x * 310.0 + local_world.z * 245.0;
			float ribs = sin(rib_phase) * (1.0 - smoothstep(0.55, 2.2, fwidth(rib_phase)));
			cloth = mix(cloth, knit * (0.65 + ribs * 0.10), max(collar, waistband));
			float chain = (1.0 - smoothstep(0.004, 0.011, center)) * front * smoothstep(0.774, 0.816, height)
				* (1.0 - smoothstep(collar_height - 0.016, collar_height, height));
			cloth += trim * chain * (0.13 + zipper * close_detail * 1.4);
			float pull = (1.0 - smoothstep(0.62, 1.0, max(center / 0.013, abs(height - 1.27) / 0.024))) * front;
			cloth = mix(cloth, art_color(vec3(0.44, 0.38, 0.31)), pull * 0.71);
			body = mix(knit * (0.70 + knee * 0.11 + shell_fold * 0.05), trim * 0.80, leg_trim * 0.95);
		}
		body = mix(body, cloth, coat);
		// Work jackets have slanted double welts. The teeth, stops and
		// pull are in the same bind space as the coat, including the zip
		// continuing through the colour blocks on the windbreaker.
		float hardware = 0.0;
		if (jacket_panel && !beach_cut && !groom) {
			if (pockets && !freight_worker && !quiet_park_uniform) {
				body *= 1.0 - welt*0.29 - inner_welt*0.48;
				float lip = welt*(1.0-smoothstep(0.001,0.003,abs(slant-0.008)));
				body += art_color(vec3(0.66,0.59,0.48))*lip*needle*0.37*close_detail;
				seam_height += 0.002*welt - 0.001*inner_welt;
			}
			float placket = front*smoothstep(.84,.85,height)*(1.-smoothstep(1.39,1.397,height));
			if (pattern==SPORT || raincoat) {
				float strip = (1.0-smoothstep(0.009,0.015,center))*placket;
				float chain = (1.0-smoothstep(0.002,0.006,center))*placket;
				float teeth = mix(0.38,0.92,step(0.5,fract(height*172.0+step(local_world.x,0.0)*0.5)));
				vec2 loop = abs(vec2(local_world.x+(height-1.337)*.18,height-1.332));
				float pull = (1.-smoothstep(.81,1.,max(loop.x/.007,loop.y/.019)))*front;
				pull*=smoothstep(.56,.92,max(loop.x/.003,loop.y/.011));
				hardware = max(pull,chain*teeth)*close_detail;
				seam_height += strip*0.0015 + pull*0.002;
				body *= 1.0-0.53*strip;
			}
			body = mix(body,art_color(vec3(0.85,0.74,0.55)),hardware);
		}
		if (arm_panel && light_shirt) {
			float sleeve_hem=abs(center-.364);
			float stitch=1.-smoothstep(.0005,.002,abs(sleeve_hem-.0025));
			float inset=1.-smoothstep(.001,.004,sleeve_hem);
			seam_height-=inset*.001;
			body*=1.-inset*.25+stitch*.15*close_detail;
		}
		float rib = smoothstep(0.64, 0.683, center) * (1.0 - smoothstep(0.72, 0.74, center));
		float band = 1.0 - smoothstep(0.006, 0.013, abs(center - 0.695));
		if (pattern!=BLAZER) body *= 1.0 - rib * 0.45 + band * 0.30;
		float opening = height - center * center * 5.15;
		float neckline = smoothstep(1.37, 1.413, opening);
		body *= 1.0 - neckline * 0.31;
		// Contact at the chin and below the jacket. Keep the fabric hue
		// legible when sunlight is behind the character.
		float jaw_shadow = smoothstep(1.2, 1.412, height) * (1.0 - smoothstep(0.07, 0.2, center));
		float tuck = smoothstep(0.705, 0.838, height) * (1.0 - smoothstep(0.82, 0.876, height));
		body *= 1.0 - 0.33 * jaw_shadow - (pants?.16:.23) * tuck;

		float shoulders = smoothstep(1.02, 1.35, height) * max(0.0, facing.y);
		float hems = (1.0 - smoothstep(0.12, 0.37, height)) * 0.65;
		float damp = wetness * clamp((shoulders + hems) * (0.82 + fabric.y), 0.0, 1.0);
		body *= 1.0 - damp * 0.37;
		float hands = 0.0;
		float neck = 0.0;
		if(groom && (jacket_panel || arm_panel)){
			float gap=clamp((height-.993)*.223,.003,.069);
			float shirt=(1.-smoothstep(gap-.003,gap,center))*front*smoothstep(1.003,1.023,height);
			float lip=1.-smoothstep(.0,.013,abs(center-gap));
			float pleat=.5+.5*cos(local_world.x*393.);
			vec3 marcella=ivory*(.95-.4*lip+.071*pleat*close_detail);
			float stud=length(vec2(center,mod(height-.056,.076)-.038));
			marcella=mix(marcella,ink,(1.-smoothstep(.003,.006,stud))*step(height,1.309));
			body=mix(art_color(vec3(.102,.073,.154)),marcella,shirt);
		}
		// The collar, wrist bands and throat share the skinned body draw.
		bool wristband = detail == 3;
		if (detail == 2 || wristband) {
			float around = (detail == 2) ? atan(local_world.x,local_world.z+0.00001) : atan(height-1.28,local_world.z+0.04);
			float ribbing = cos(around*42.0) * (1.0-smoothstep(0.02,0.09,fwidth(around)));
			float edge = detail == 2 ? height + 0.25*(local_world.z+.004) - (pattern==SPORT?1.415:1.405) : center - 0.722;
			vec3 trimmings = mix(jacket.rgb, art_color(vec3(0.07,0.054,0.091)), 0.39);
			float banding = 1.0 - smoothstep(0.002,0.006,abs(edge));
			if(pattern==BLAZER || pattern==FLANNEL){
				trimmings=groom?ivory*.91:mix(ivory,art_color(vec3(.688,.726,.76)),outfit==0?.59:.08);
			}
			if(raincoat && !beach_cut)trimmings=ink*.52+mix(jacket.rgb,art_color(vec3(.98,.667,.084)),outfit==0?.78:.12)*.06;
			if(pattern==FREIGHT)trimmings=mix(ink,jacket.rgb,.103);
			bool knitted=pattern==VARSITY || pattern==TEE || pattern==SWEATSHIRT;
			body=mix(trimmings,ivory,banding*(pattern==VARSITY?.67:.0));
			body*=.95+(knitted?.112:.016)*ribbing;
			if((pattern==SPORT || raincoat || pattern==FREIGHT) && !wristband)body*=1.-piping*.67;
			hands = 0.0;
			neck = 0.0;
		} else if (detail == 4) {
			neck = 1.0;
		} else if ((detail >= 7 && detail <= 10) || detail==19) {
			hands = 1.0;
		} else if (detail == 11) {
			float roll=1.-smoothstep(.001,.005,abs(center-.532));
			body=mix(cloth,ivory,.26)*(1.-.26*roll);
		} else if (detail == 12 || detail == 15) {
			body = pattern==BLAZER ? mix(ink,jacket.rgb,.26) : cloth;
			body*=detail==12?.88:1.07;
			if (groom) body=art_color(vec3(.20,.112,.242));
		} else if(detail==28) {
			body=groom?ivory*.98:mix(ivory,art_color(vec3(.688,.726,.76)),outfit==0?.59:.08);
			body*=.89+.12*smoothstep(1.342,1.385,height);
		} else if (detail == 13) {
			body = ivory*.91;
		} else if (detail == 14) {
			hardware=pattern==FLANNEL?.23:.84;
			body = pattern==BLAZER ? art_color(vec3(.216,.158,.122)):art_color(vec3(.82,.75,.63));
		} else if (detail == 16 || detail == 17) {
			if (pattern==SWEATSHIRT) {
				float edge=1.-smoothstep(.003,.006,abs(height-1.343));
				body=mix(jacket.rgb,ivory,.048)*(.79-.11*edge);
			} else {
				float flap=smoothstep(.002,.008,abs(height-1.207));
				body=cloth*(.77+.20*flap);
			}
		}
		if(groom && (jacket_panel || detail==28)){
			// Pinch the middle of the bow, then let each wing open
			// towards the collar points. Red silk folds catch side light.
			float wing=clamp(center/.057,.0,1.);
			float w=.009+.016*wing;
			float u=(height-1.338+.002*wing)/w;
			float rim=max(abs(u),wing+.066*u*u);
			float knot=max(center/.012,abs(height-1.338)/.013);
			float ribbon=(1.-smoothstep(.92,1.,rim))*front;
			float tie=(1.-smoothstep(.88,1.05,knot))*front;
			float satin=.69+.17*cos(6.*u)+.23*wing;
			vec3 silk=art_color(vec3(.79,.078,.196));
			body=mix(body,silk*satin,ribbon);
			body=mix(body,silk*(1.13-knot*.57),tie);
			seam_height+=ribbon*(satin*.004)+tie*.003;
		}
		if(beach_cut) {
			if(jacket_panel || arm_panel)body=resort_shirt(local_world,arm_panel,close_detail);
			if(detail==15)body=jacket.rgb*.74;
			if(detail==20 || (detail==0 && height>.5))body=board_shorts(local_world,close_detail);
		}
		bool bib=jacket_panel || detail==12 || detail==14 || detail==15 || detail==16 || detail==28;
		if(!beach_cut && bib){
			if(office_badge)body=office_pass(local_world,body,front,close_detail,hardware);
			if(stall>0)body=festival_livery(body,local_world,front,back,weave_detail);
		}
		if(pattern==DUTY && air_uniform && !pants && !beach_cut)body=air_shirt(local_world,detail,body,fabric.x,close_detail,hardware);
		float skin = max(neck, hands);
		float strength = woven || pants || detail==20 || detail==28 ? 1.0 : 0.0;
		vec3 drape_normal = fabric_relief(VERTEX,NORMAL,seam_height,panel,slope);
		NORMAL = normalize(mix(NORMAL,drape_normal,close_detail*strength*(1.0-skin)*0.85));
		float texture_value = 0.0;
		if (skin < 0.99 && detail!=14 && detail<29) {
			bool wool=pants && (pattern==BLAZER || groom || pattern==SWEATSHIRT);
			texture_value = dress_surface(local_world, VERTEX, NORMAL, raincoat && !pants && !beach_cut, !pants || wool);
		}
		float falloff = 1.0-0.34*smoothstep(1.388,1.485,height);
		vec3 skin_tone = complexion.rgb*falloff;
		if (detail==10 || detail==19) {
			float limb=detail==10?center:height;
			float hemline=detail==19?.533:((pattern==FLANNEL || pattern==DUTY)?.575:.374);
			float occlusion=smoothstep(.0,.041,abs(hemline-limb));
			float wrist=detail==10?smoothstep(.69,.759,limb):0.;
			skin_tone*=.78+.218*occlusion-.032*wrist;
		}
		if ((detail>=7 && detail<=9) || (detail==10 && center>.75)) {
			float knuckle = 1.0-smoothstep(0.0,0.015,min(abs(center-0.828),abs(center-0.866)));
			float pressure = smoothstep(0.86,0.897,center);
			float palm = 1.0-smoothstep(1.246,1.272,height);
			float wrist = smoothstep(.741,.782,center);
			float pores = texture(weave,vec2(local_world.z+height*0.69,center)*5.0).g-0.5;
			float hand_tone=detail==10?.966:(.66+.22*wrist);
			skin_tone *= (hand_tone+.055*pores)*(1.-.085*knuckle);
			skin_tone *= mix(vec3(1.0),vec3(1.05,0.96,0.93),max(pressure,knuckle));
			skin_tone = mix(skin_tone,art_color(vec3(0.83,0.54,0.42)),palm*0.21);
			if (detail == 9) { skin_tone = mix(skin_tone,art_color(vec3(0.96,0.75,0.65)),0.47); }
		}
		if (skin>.99 && detail!=9) {
			skin_tone=exposed_skin(VERTEX,local_world,detail,blink_phase,skin_tone,NORMAL);
		}
		float response = clamp(.99+.47*fabric.x+wrinkle+texture_value*.61,.48,1.47);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		response=clamp(response*(1.+.28*fabric.x+.31*texture_value+.51*wrinkle),.38,1.63);
#endif
		if(hardware>.1 || detail==2 || detail==28 || (raincoat && !beach_cut))response=mix(response,1.,.5);
		if (pattern==BLAZER || pattern==FLANNEL) {
			response=mix(response,1.,.43*front*(1.-smoothstep(.0,.086,center)));
		}
		ALBEDO = mix(body*response,skin_tone,skin);
		float fabric_roughness = mix(0.83,0.52,damp)+0.13*fabric.y;
		if (raincoat && !beach_cut) {
			fabric_roughness = mix(fabric_roughness, mix(0.54, 0.28, wetness), coat * (1.0 - neck));
		}
		ROUGHNESS = mix(fabric_roughness, 0.32, tape_mask);
		ROUGHNESS = mix(ROUGHNESS,0.58-wetness*0.19,skin);
		ROUGHNESS = mix(ROUGHNESS,0.29,hardware);
		METALLIC = hardware*0.58;
		SPECULAR = mix(0.5, 0.84, tape_mask);
		if (injury > 0.0) {
			// Bind-space stains stay pinned to the fabric through a tumble.
			vec2 p = local_world.xy;
			p.x *= blink_phase < 0.5 ? -1.0 : 1.0;
			float chest = length((p - vec2(0.10, 0.96)) * vec2(1.21, 0.81));
			float leg = length((p + vec2(0.09, -0.45)) * vec2(1.75, 0.95)) + 0.03;
			float grain = fabric.x * 0.16 + fabric.y * 0.032;
			float edge = min(chest, leg) + grain + 0.01 * sin(p.y * 95.0 + p.x * 41.0);
			float area = 0.044 + 0.12 * injury;
			float stain = (1.0 - smoothstep(area - 0.017, area + 0.03, edge)) * smoothstep(0.0, 0.12, injury);
			vec3 pigment = art_color(vec3(0.55 + grain * 2.5, 0.034, 0.091));
			ALBEDO = mix(ALBEDO, pigment, 0.94 * stain);
			ROUGHNESS = mix(ROUGHNESS, 0.36, stain);
		}
	}
	float cut=UV2.y-3.;
	bool exposed=UV2.y>1.5 && (abs(cut-4.)<.1 || (cut>6.5 && cut<10.5) || abs(cut-19.)<.1 || abs(cut-21.)<.3);
	float facing_view = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float edge = 1.0 - smoothstep(0.01, 0.22, facing_view);
	float highlight = smoothstep(-0.36, 0.71, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	ALBEDO = mix(ALBEDO, art_color(vec3(0.09, 0.04, 0.145)), edge * 0.27);
	EMISSION = ALBEDO * (0.11 + highlight * 0.053)
		+ art_color(vec3(0.36, 0.243, 0.16)) * highlight * pow(max(0.0, 1.0 - facing_view), 2.0);
	if(exposed){
		EMISSION=ALBEDO*art_color(vec3(.324,.255,.224))*(.82+.31*highlight);
		SPECULAR=.26;
	}
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	EMISSION=EMISSION*.49+street_bounce(ALBEDO,NORMAL,VIEW,mat3(VIEW_MATRIX),exposed?1.:0.,wetness);
#endif
}
