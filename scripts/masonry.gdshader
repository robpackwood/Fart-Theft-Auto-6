shader_type spatial;

#include "res://scripts/surface_grain.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/stone_finish.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"
#include "res://scripts/surface_relief.gdshaderinc"
float room_lottery(vec2 id){return mineral_hash(id);}
#include "res://scripts/after_hours.gdshaderinc"
#include "res://scripts/facade_lighting.gdshaderinc"
// x = wide downtown bays, y = windows per upper shaft, z = crown style,
// w = frontage number + 1. Zero is shared by other stonework on the island.
uniform vec4 bay_plan = vec4(0.);
uniform sampler2DArray spalling : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wall_height : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wall_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 scan_mean;
uniform vec3 scan_gain;
global uniform vec4 gas_sun;
uniform float depth_scale = 0.0;
uniform vec4 wall_color : source_color;
uniform sampler2D wall_photo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wall_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float tile_size = 2.0;
uniform bool brickwork;
uniform bool precast;
uniform bool wet = false;
varying vec3 position_world;
varying vec3 normal_world;
varying vec3 wall_at;
varying float height;
varying flat float base_y;

void vertex() {
	position_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_world = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	wall_at = position_world - MODEL_MATRIX[3].xyz;
	height = length(MODEL_MATRIX[1].xyz);
	base_y = MODEL_MATRIX[3].y - height*0.5;
}

void fragment() {
	vec2 p = abs(normal_world.y) > 0.5 ? position_world.xz : vec2(
		abs(normal_world.x) > 0.5 ? -sign(normal_world.x) * position_world.z : sign(normal_world.z) * position_world.x,
		-position_world.y);
	// Preserve course spacing and keep the same stone finish around corners.
	vec2 lot = floor(MODEL_MATRIX[3].xz + 0.5);
	float finish = mineral_hash(lot);
	vec2 uv = p / tile_size + vec2(finish, mineral_hash(lot.yx + 7.8));
	vec3 eye = CAMERA_POSITION_WORLD-position_world;
	vec2 projected = abs(normal_world.y) > 0.5 ? eye.xz : vec2(
		abs(normal_world.x) > 0.5 ? -sign(normal_world.x)*eye.z : sign(normal_world.z)*eye.x, -eye.y);
	vec2 slope = projected / max(0.0001,max(length(eye)*0.35,abs(dot(eye,normal_world))));
	vec2 dpdx = dFdx(p), dpdy = dFdy(p);
	float footprint_m = max(length(dpdx),length(dpdy));
	float near_detail = 1.0-smoothstep(0.006,0.043,footprint_m);
	float medium = 1.0-smoothstep(0.041,0.135,footprint_m);
	float lift = 0.0;
	float roughness_shift = 0.0;
	float cavity = 0.0;
	vec3 scan;
	uv = scan_surface(wall_height,wall_arm,uv,slope,scan_mean,scan_gain,depth_scale,scan);
	// A mortar recess moves the lookup, not the size of the camera pixel.
	// Use the undisplaced footprint for both the photograph and its normal.
	vec3 detail = textureGrad(wall_photo,uv,dpdx/tile_size,dpdy/tile_size).rgb;
	vec3 neutral = max(textureLod(wall_photo, vec2(0.5), 10.0).rgb,vec3(0.017));
	vec3 contrast = detail / neutral;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	contrast = pow(max(contrast,vec3(.001)),vec3(.595));
#endif
	float grain = clamp(dot(contrast, vec3(0.33, 0.56, 0.11))-1.0,-0.63,0.72);
	float weather=mineral_field(p*vec2(3.51,0.45));
	float cracks=mineral_field(p*vec2(13.45,1.79));
	float bloom=smoothstep(0.65,1.04,0.61*weather+0.54*cracks);
	vec3 relief=textureGrad(wall_normal,uv,dpdx/tile_size,dpdy/tile_size).rgb;
	float mottling = mineral_field(p * vec2(0.49, 0.63) + lot);
	float stain = 0.81 + 0.28 * mottling;
	float vertical = 1.0 - abs(normal_world.y);
	float splash = vertical * (1.0 - smoothstep(0.18, 1.05, position_world.y));
	float streak = smoothstep(0.52, 0.79, weather * 0.64 + cracks * 0.36);
	float damp = wet ? max(streak * vertical * 0.66, splash) : 0.0;
	// Preserve the mineral colours and pale joints of the brick photograph.
	// Render stucco as a fine-grained coat over the wall pigment.
	vec3 masonry = wall_color.rgb * (1.0 + grain * (precast ? 0.92 : 1.53));
	// Sample a second, differently oriented aggregate scan at a finer scale.
	// Fade its pores before they become subpixel instead of amplifying noise.
	float pores = 0.0;
	if (near_detail > 0.0) {
		vec2 detail_uv = vec2(p.y,-p.x)*1.71 + vec2(finish,lot.x*0.077);
		vec2 micro = textureGrad(aggregate_normal,detail_uv,vec2(dpdx.y,-dpdx.x)*1.71,vec2(dpdy.y,-dpdy.x)*1.71).rg - vec2(0.5);
		vec2 wear = textureGrad(aggregate_arm,detail_uv,vec2(dpdx.y,-dpdx.x)*1.71,vec2(dpdy.y,-dpdy.x)*1.71).rg;
		float amount = near_detail * (precast ? 0.49 : (brickwork ? 0.22 : 0.30));
		relief.xy = clamp(relief.xy+vec2(-micro.y,micro.x)*amount,vec2(0.01),vec2(0.99));
		pores = (1.0 - smoothstep(0.51,0.92,wear.x))*amount;
		roughness_shift = amount*(wear.y-0.83)*0.56;
	}
	if (brickwork) {
		vec3 brick = clamp(contrast,vec3(0.37),vec3(1.75));
		float lime = smoothstep(0.048, 0.32, brick.b - brick.r);
		masonry = wall_color.rgb * mix(brick, vec3(1.0+grain), 0.36);
		// The exposed brick ranges from smoked clay to ochre. Old lime
		// wash clings to the recesses on a few weathered lots.
		masonry *= mix(vec3(0.72,0.69,0.73),vec3(1.13,1.04,0.89),finish);
		float wash = smoothstep(0.58, 0.81, mottling*0.63 + weather*0.29 - grain*0.36);
		masonry = mix(masonry, art_color(vec3(0.83,0.78,0.7))*(1.0+grain), wash*0.52*step(0.54,finish));
		masonry = mix(masonry, art_color(vec3(0.86,0.79,0.68)), lime * 0.46);
		// Recessed mortar gathers moisture and the fired faces shed it.
		// Sample the actual courses instead of laying a second grid over them.
		float mortar = smoothstep(0.025,0.21,-scan.b-scan.r*0.41) * smoothstep(0.05,0.34,brick.b-brick.r);
		float firing = mineral_field(p*vec2(0.81,3.53)+lot);
		masonry *= mix(vec3(0.88,0.80,0.74),vec3(1.13,1.14,1.09),firing);
		masonry = mix(masonry,art_color(vec3(0.65,0.59,0.48))*(1.0+grain*0.71),mortar*0.41);
		// Stretch the firing variation along the beds. Keep mortar
		// continuous across the independently colored regions.
		float course = mineral_field(p*vec2(1.82,8.74)+lot*.127);
		float kiln_shift = (course-.5)*(1.-mortar)*medium;
		masonry *= 1.+vec3(.32,.43,.51)*kiln_shift;
		float salts = smoothstep(.53,.85,.36*mottling+.42*cracks+.22*weather);
		masonry=mix(masonry,art_color(vec3(.68,.614,.55)),salts*(.27+.32*mortar)*medium);
		cavity = mortar*0.2;
		roughness_shift += mortar*0.12;
		damp = wet ? max(damp,mortar*0.78) : damp;
	} else if (precast) {
		// Cast panels. Align the vertical joints with the piers and set
		// formwork tie recesses into the face on either side of the seam.
		float run = abs(normal_world.x) > 0.5 ? wall_at.z : wall_at.x;
		vec2 panel = vec2(run / 2.95 + 0.5, (position_world.y-0.443) / 1.55);
		vec2 edges = (0.5-abs(fract(panel)-0.5))*vec2(2.95,1.55);
		float pixel = max(0.002,max(fwidth(run),fwidth(position_world.y)));
		vec2 seam = 1.0-smoothstep(vec2(0.0), vec2(0.009+pixel), edges);
		float joint = max(seam.x,seam.y);
		float fade = vertical * (1.0-smoothstep(0.016,0.082,pixel));
		float tie = length(edges - vec2(0.23,0.32));
		float hole = 1.0-smoothstep(0.013,0.019+pixel,tie);
		float rim = 1.0-smoothstep(0.020,0.025+pixel,tie);
		masonry *= 1.0 + vertical*(mineral_hash(floor(panel)+lot)-0.5)*0.12;
		masonry *= 1.0 + fade * (rim*0.21 - hole*0.72 - joint*0.41);
		// Tie holes are inset and form a slightly raised lip. A narrow
		// strip below old fixings picks up ferric stains after rain.
		float tie_y = fract(panel.y)*1.55;
		float drop = mod(0.32 - tie_y,1.55);
		float rust = (1.0-smoothstep(0.006,0.031+pixel,abs(edges.x-0.23)));
		rust *= (1.0-smoothstep(0.028,0.28,drop))*smoothstep(0.39,0.81,cracks)*fade;
		masonry = mix(masonry,art_color(vec3(0.55,0.29,0.13)),rust*0.55);
		float bleed = (1.0-smoothstep(0.012,0.095,edges.x))*streak*vertical;
		masonry *= 1.0 - bleed*0.22;
		lift += (rim*0.0014 - hole*0.0064 - joint*0.0042)*fade;
		cavity = (joint*0.33 + hole*0.42)*fade;
		roughness_shift += bleed*0.11;
	} else if (height > 2.6 && depth_scale == 0.0) {
		// Salt-softened plaster gives way to coursed limestone at street level.
		vec2 blocks = vec2(p.x/0.87, (position_world.y-0.11)/0.33);
		vec2 footprint = fwidth(blocks);
		blocks.x += 0.5 * mod(floor(blocks.y), 2.0);
		vec2 d = 0.5-abs(fract(blocks)-0.5);
		vec2 groove = 1.0-smoothstep(vec2(0.0),vec2(0.012,0.036)+footprint,d);
		float cut = max(groove.x,groove.y)*(1.0-smoothstep(0.05,0.22,footprint.y));
		float stone = mineral_hash(floor(blocks)+lot);
		float base = 0.77 + 0.33 * floor(4.0*finish);
		float low = vertical*(1.0-smoothstep(base-0.015,base,position_world.y));
		vec3 rock = art_color(mix(vec3(0.49,0.46,0.42),vec3(0.83,0.76,0.63),finish));
		masonry = mix(masonry, rock * (0.88 + stone*0.21 + grain*1.17 - cut*0.34), low);
		lift -= cut*low*0.0053;
		cavity = cut*low*0.28;
		roughness_shift += low*(stone-0.46)*0.2;
		masonry *= 1.0 - vertical*0.19*smoothstep(0.62,0.85,mottling*0.43+weather*0.3+cracks*0.3-grain*0.6);
	}
	// An irregular mineral tide line at the top of the damp base course.
	float wick = position_world.y-(0.24+0.31*mottling+0.14*weather+grain*0.11);
	float lower = (1.0-smoothstep(-0.22,0.045,wick))*vertical;
	float salt = (1.0-smoothstep(0.023,0.085,abs(wick)))*smoothstep(0.35,0.68,cracks+grain*0.59);
	masonry = mix(masonry,art_color(vec3(0.86,0.82,0.69)),salt*vertical*medium*0.32);
	masonry *= 1.0 - lower*(0.16+0.17*streak) - pores*0.59;
	if (wet) { damp = max(damp,lower); }
	masonry*=0.97+0.094*weather-0.17*bloom;
	masonry*=1.0-clamp((0.51-relief.g)*0.71,-0.16,0.21);
	masonry *= mix(1.0,stain,0.44);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// The grain mask above is in paint space for the mortar and salt
	// thresholds. Restore the scan's contrast on the linear wall colour.
	masonry *= clamp(1.0 + 0.88*grain + 0.38*scan.r,0.46,1.62);
	if (near_detail>.0) {
		// Split fine fired-clay variation from the colour of the block.
		// Use the existing height map to cast contact shadows into joints.
		vec2 du=dpdx/tile_size,dv=dpdy/tile_size;
		vec3 base=textureGrad(wall_photo,uv,du*4.5,dv*4.5).rgb;
		vec3 grit=(detail-base)/max(detail+base,vec3(.035));
		masonry*=1.+clamp(grit,-.4,.46)*near_detail*.73;
		if(depth_scale>0. && vertical>.5) {
			vec2 sun=vec2(abs(normal_world.x)>.5?-sign(normal_world.x)*gas_sun.z:
				sign(normal_world.z)*gas_sun.x,-gas_sun.y);
			float incidence=max(.0,dot(gas_sun.xyz,normal_world));
			vec2 step_uv=sun*depth_scale*.19;
			float h1=textureGrad(wall_height,uv+step_uv,du,dv).r;
			float h2=textureGrad(wall_height,uv+step_uv*2.4,du,dv).r;
			float raised=max((h1-scan_mean.b)*scan_gain.b-.19*incidence,
				(h2-scan_mean.b)*scan_gain.b-.456*incidence);
			float recess=smoothstep(.09,.39,raised-scan.b)*near_detail;
			masonry*=1.-recess*(.12+.42*gas_sun.w*smoothstep(.0,.28,incidence));
			cavity+=.16*recess;
		}
	}
#endif
	float under_cap=vertical*(1.-smoothstep(.03,1.41,height*.5-wall_at.y));
	float age=.46+.52*mineral_hash(lot+vec2(17.34,5.));
	float paths=clamp(.21+.32*streak+.59*under_cap+.71*splash,.0,1.);
	float absorb=brickwork?.86:(precast?.46:.62);
	masonry=stone_finish(masonry,p,dpdx,dpdy,lot,age,absorb,paths,wet?1.:0.,
		brickwork?.025:(precast?.49:.21),lift,roughness_shift);
	ALBEDO = mix(masonry, masonry * vec3(0.69, 0.65, 0.58), splash * 0.41) * (1.0 - damp * 0.27);
	bool main_wall=bay_plan.w>.5 && min(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz))>8.85;
	if (height > 2.10 && vertical > 0.5 && main_wall) {
		// Paint the low reflected street light, the cornice shadow and the
		// narrow contact edge under each window shade directly onto the wall.
		float across = abs(normal_world.x) > 0.5 ? wall_at.z : wall_at.x;
		float floor_y = position_world.y;
		float eaves = height * 0.5 - wall_at.y;
		float canopy = smoothstep(0.0, 0.27, 2.10 - floor_y) * (1.0 - smoothstep(0.26, 0.66, 2.10 - floor_y));
		float bay = abs(mod(across + 1.475, 2.95) - 1.475);
		float sill = mod(0.61 - floor_y, 1.55);
		float recess = (1.0 - smoothstep(0.04, 0.23, sill)) * (1.0 - smoothstep(0.89, 1.07, bay));
		float top = max(1.0 - smoothstep(0.035, 0.51, eaves), canopy);
		float falloff = smoothstep(0.26, 1.1, floor_y);
		float shaded = 1.0 - (1.0 - 0.39 * top) * (1.0 - 0.37 * recess) * (0.67 + 0.33 * falloff);
		ALBEDO *= mix(vec3(1.0), vec3(0.13, 0.19, 0.42), shaded);
		ALBEDO *= mix(vec3(0.82, 0.80, 0.92), vec3(1.04, 1.03, 1.0), smoothstep(0.4, height * 0.74, floor_y));
		// Warm Jambs and a distant pane follow the same tenant as the
		// physical glass. Omit the window hidden behind the store name.
		float row=floor((floor_y-.435)/1.55);
		float center_y=1.21+row*1.55;
		float center_x=round(across/2.95)*2.95;
		bool front=normal_world.z>.5;
		bool present=row>=1. && center_y<base_y+height-.46 && !(front && row<1.5 && abs(center_x)<1.);
		float reach=length(eye);
		float far_wall=smoothstep(175.,194.,reach);
		float half_width=bay_plan.x>.5?1.005:.8;
		vec2 delta=vec2(across-center_x,floor_y-center_y);
		vec2 margin=vec2(half_width,.537)-abs(delta);
		float panel=present?smoothstep(-.053,.041,min(margin.x,margin.y)):.0;
		float frame=abs(delta.x)<.035?.51:1.;
		float pane=panel*far_wall;
		float occlusion=(present?1.:.0)*(1.-smoothstep(.001,.13,abs(min(margin.x,margin.y)+.1)));
		ALBEDO*=1.-.27*occlusion;
		ALBEDO=mix(ALBEDO,art_color(vec3(.13,.24,.36))*frame,pane);
		// Follow the cast sill above the fragment. Omit the front sign
		// bay and the unglazed ground-floor openings. Never restart a
		// streak across the top of the next window.
		float row_above=floor((floor_y+.96)/1.55);
		float line=.59+1.55*row_above;
		float down=line-floor_y;
		bool outlet=line<base_y+height-1.02 && row_above>=.0 &&
			!(front && (row_above<.5 || (row_above<1.5 && abs(center_x)<1.))) &&
			!(row_above<.5 && abs(center_x)<1.);
		vec4 erosion=vec4(.0);
		if(medium>.0){
			float seed=mineral_hash(lot+normal_world.xz*11.87+center_x);
			float edge=1.-smoothstep(1.19,1.473,bay);
			// Explicit derivatives keep the source stable across mirrored
			// outlets, the roofline and the sides of neighbouring panels.
			vec2 unit=vec2(normal_world.z-normal_world.x,1.);
			vec2 scale=unit*vec2(.836,.631);
			// Stone dentils and rolled steel project below the roof deck.
			// Start at their underside so the strong deposits stay visible.
			float ledge=bay_plan.w<2.5?.486:(bay_plan.w<3.5?.359:(bay_plan.w<4.5?.54:.108));
			float trail=eaves-ledge;
			if(trail>-.07 && trail<1.58){
				vec3 loc=vec3(.836*delta.x+seed,clamp(.631*trail,.025,.994),floor(seed*7.99));
				erosion=textureGrad(spalling,loc,dpdx*scale,dpdy*scale)*edge*smoothstep(-.07,.018,trail);
			}
			if(outlet && down<1.12){
				float sample_id=mineral_hash(vec2(seed*91.37,line+sign(delta.x)*2.83));
				float end=bay-.917;
				float mask=1.-smoothstep(.046,.36+grain*.1,abs(end));
				vec3 loc=vec3(.51+end*1.147,clamp(.873*down,.018,.99),floor(sample_id*7.99));
				scale=unit*vec2(1.147*sign(delta.x),.873);
				erosion=max(erosion,textureGrad(spalling,loc,dpdx*scale,dpdy*scale)*mask);
			}
			erosion*=medium*age*(.81+.68*weather);
		}
		float damp_base=1.-smoothstep(.18,.46+.37*weather,floor_y);
		float grime=medium*(.35+.65*weather)*damp_base;
		float chalk=erosion.g*(.47+.48*absorb);
		float chip=erosion.b;
		float ferric=erosion.a*(precast?.81:.54);
		float saturation=erosion.r*(wet?.72:.44);
		ALBEDO*=max(vec3(.22),1.-vec3(.36,.32,.27)*grime-vec3(.91,1.,.95)*saturation);
		ALBEDO=mix(ALBEDO,art_color(vec3(.56,.266,.106))*(1.+grain),ferric);
		ALBEDO=mix(ALBEDO,art_color(vec3(.67,.631,.55))*(1.+grain),chalk*(wet?.24:.43));
		ALBEDO*=1.-chip*.29;
		lift+=.0012*chalk-.0048*chip;
		cavity+=chip*.27;
		roughness_shift+=chalk*.12+chip*.11-grime*(wet?.21:.058)-saturation*(wet?.39:.07);
		if(gas_sun.w<.03) {
			vec2 bump=(relief.xy-.5)*vec2(normal_world.z-normal_world.x,1.)*1.83;
			float normal_incidence=clamp(1.+bump.y*1.31,.26,1.77);
			float radius=abs(abs(across)-1.472);
			float lamp_z=2.37;
			float edge=abs(abs(across)-4.18);
			float recess_light=wall_beam(vec2(radius,floor_y-lamp_z),.38,5.46);
			float uplight=wall_beam(vec2(edge,floor_y-lamp_z),.22,9.22);
			float cap=wall_beam(vec2(radius,eaves-.21),.48,4.2)*step(.27,eaves);
			float cooler=step(.67,finish);
			vec3 tone=art_color(mix(vec3(1.,.664,.348),vec3(.408,.797,1.),cooler));
			vec3 bounce=art_color(mix(vec3(.52,.72,1.),vec3(1.,.49,.26),cooler));
			vec2 glow=vec2(abs(across)-.707,(floor_y-1.562)*.52);
			float sconce=1.-smoothstep(.018,.84,dot(glow,glow));
			vec3 base_light=art_color(vec3(1.,.58,.243));
			EMISSION=base_light*ALBEDO*(.52*sconce+.17*canopy);
			float coverage=smoothstep(2.26,2.54,floor_y);
			EMISSION+=tone*(.123+ALBEDO*1.34)*(recess_light+.62*uplight)*normal_incidence*coverage;
			EMISSION+=bounce*ALBEDO*(.27*top+.76*cap)*clamp(1.-bump.y*1.26,.22,1.65);
			if(present) {
				vec3 center=vec3(abs(normal_world.x)>.5?sign(normal_world.x)*4.57:center_x,
					center_y,abs(normal_world.z)>.5?sign(normal_world.z)*4.57:center_x);
				center.xz+=MODEL_MATRIX[3].xz;
				float suite=room_lottery(floor(center.xz*2.)+vec2(17.,9.)*floor(center.y));
				float level=room_lottery(floor(center.xz*.085)+vec2(floor(center.y),4.1));
				vec4 lamp=pane_lamp(center,suite,level,bay_plan.y>1.);
				vec3 heat=art_color(lamp.rgb);
				float local=smoothstep(.0,.106,min(1.475-bay,.775-abs(delta.y)));
				EMISSION+=reveal_wash(delta,vec2(half_width,.537),bump,ALBEDO,lamp.a,heat)*local;
				EMISSION=mix(EMISSION,heat*lamp.a*frame*(.57+.22*delta.y),pane);
			}
		}
	} else if(vertical>.5 && bay_plan.y>1. && base_y>3. && height>2.9){
		float across=abs(normal_world.x)>.5?wall_at.z:wall_at.x;
		float count=bay_plan.y;
		float pitch=5.76/count;
		float center_x=(clamp(floor(across/pitch+count*.5),.0,count-1.)+.5-count*.5)*pitch;
		float row=floor((position_world.y-base_y)/1.34);
		float center_y=base_y+.67+row*1.34;
		vec2 delta=vec2(across-center_x,position_world.y-center_y);
		vec2 half_size=vec2(pitch*(bay_plan.z<.5?.345:(bay_plan.z<1.5?.385:.45)),
				bay_plan.z<.5?.58:(bay_plan.z<1.5?.425:.47));
		float lip=abs(min(half_size.x-abs(delta.x),half_size.y-abs(delta.y)));
		ALBEDO*=.71+.29*smoothstep(.044,.21,lip);
		if(gas_sun.w<.03){
			vec3 center=vec3(abs(normal_world.x)>.5?sign(normal_world.x)*3.138:center_x,
				center_y,abs(normal_world.z)>.5?sign(normal_world.z)*3.138:center_x);
			center.xz+=MODEL_MATRIX[3].xz;
			float suite=room_lottery(floor(center.xz*2.)+vec2(17.,9.)*floor(center.y));
			float level=room_lottery(floor(center.xz*.085)+vec2(floor(center.y),4.1));
			vec4 lamp=pane_lamp(center,suite,level,true);
			vec2 bump=(relief.xy-.5)*vec2(normal_world.z-normal_world.x,1.)*1.9;
			float local=smoothstep(.0,.088,min(pitch*.5-abs(delta.x),.67-abs(delta.y)));
			float cone=wall_beam(vec2(abs(across)-2.862,position_world.y-base_y),.21,6.33);
			vec3 tint=art_color(mix(vec3(.47,.87,1.),vec3(1.,.54,.26),step(.57,finish)));
			EMISSION=reveal_wash(delta,half_size,bump,ALBEDO,lamp.a,art_color(lamp.rgb))*local;
			EMISSION+=tint*(.11+ALBEDO)*(.164+.83*cone);
		}
	} else if(gas_sun.w<.03 && height>2.9 && base_y>=1. && vertical>.5) {
		float across=abs(normal_world.x)>.5?wall_at.z:wall_at.x;
		float rise=wall_at.y/height+.5;
		float cone=1.-smoothstep(.06,.4+1.35*rise,abs(abs(across)-2.78));
		float diffused=.37*(1.-smoothstep(.12,.94,rise))*cone+.26*smoothstep(.59,1.,rise);
		EMISSION=ALBEDO*diffused+art_color(vec3(1.,.67,.38))*.14*cone*(1.-rise);
	}
	// The pools on the stone must go dark with the matching fittings.
	if(gas_city_power.x>.5)EMISSION*=city_supply(position_world);
	// Turn the millimetre-scale relief of the joints into a view-space
	// normal. The scanned tangent-space normal still provides the grain.
	vec3 tx = dFdx(VERTEX), ty = dFdy(VERTEX);
	vec3 rx = cross(ty,NORMAL), ry = cross(NORMAL,tx);
	float determinant_uv = dot(tx,rx);
	vec3 gradient = (rx*dFdx(lift)+ry*dFdy(lift))*sign(determinant_uv)/max(abs(determinant_uv),0.0000001);
	NORMAL = normalize(NORMAL-gradient*medium);
	ALBEDO *= 1.0+0.53*scan.r+0.23*scan.b;
	NORMAL_MAP = relief;
	NORMAL_MAP_DEPTH = mix(brickwork ? 0.94 : 0.73, 0.57, damp);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	NORMAL_MAP_DEPTH*=1.+.26*near_detail*(1.-damp);
#endif
	ROUGHNESS = clamp(mix(0.81,0.32,damp)+0.14*grain+scan.g-0.094*scan.b+roughness_shift,0.15,0.99);
	AO = clamp(0.93 + grain * 0.41 - splash * 0.12 + min(0.0,scan.r) - cavity - pores*0.29,0.35,1.0);
}
