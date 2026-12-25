shader_type spatial;
#include "res://scripts/object_values.gdshaderinc"
#include "res://scripts/skin_field.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/fibres.gdshaderinc"
uniform sampler2D patches : repeat_disable, filter_linear_mipmap_anisotropic;
uniform float wetness = 0.0;
uniform float grimace = 0.0;
uniform float shirt = 0.;
uniform int lead_id=0;
uniform vec4 complexion : source_color = vec4(.84,.62,.52,1.);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D dial_tile : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ink_surface : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D knit_tile : filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D arm_skin:filter_linear_mipmap_anisotropic,repeat_enable;
// Mix prints with the jersey in paint space. art_color converts both once.
uniform sampler2D screen_print:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D inkwork:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D transfer : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool tracksuit = true;
OBJECT_VALUE vec4 belt_rotation = vec4(0,0,0,1);
OBJECT_VALUE vec2 shoulder_pull = vec2(0.);
OBJECT_VALUE vec2 knee_lift = vec2(0.);
#include "res://scripts/cotton.gdshaderinc"
OBJECT_VALUE vec4 hem_drag = vec4(0.);
OBJECT_VALUE vec3 waist = vec3(0.);
OBJECT_VALUE float hinge = 0.0;
OBJECT_VALUE vec4 rotation_at_joint = vec4(0,0,0,1);
varying vec3 object_point;
varying float gloss;
varying float bare_limb;
varying vec3 local_normal;
varying vec4 dress_point;

// Compression follows the side seam up into the armhole. The centre of
// the printed panel is in tension. A forearm swing pulls only its half
// of the shirt taut, and diagonal wrinkles relax on the returning side.
vec2 panel_folds(vec3 p,float lean) {
	float loose_panel=1.-smoothstep(.12,.331,p.y);
	float hem=abs(p.x);
	float side=smoothstep(.05,.17,hem);
	float bias=.23*p.x-.266*hem*side-.106*p.z;
	bias+=loose_panel*.017*sin(23.*p.x+10.*p.z);
	bias-=.047*lean*side;
	return vec2(p.x+.56*p.z-.22*p.y,p.y+bias)*vec2(1.76,2.067)+vec2(.33,.43);
}

float compression(vec3 p) {
	float loose_panel=1.-smoothstep(.116,.293,p.y);
	float under=smoothstep(.077,.158,abs(p.x))*(1.-smoothstep(.341,.437,p.y));
	return max(under,loose_panel)*smoothstep(-.032,.014,p.y);
}

float draw_fold(vec3 p) {
	return mix(shoulder_pull.x,shoulder_pull.y,smoothstep(-.052,.052,p.x));
}

void vertex() {
	// The skinned surface carries the unposed point through every LOD.
	dress_point=CUSTOM0;
	bare_limb=lead_id>0 && (UV.x==19. || UV.x==20. ||
		(UV.x==80. && CUSTOM0.w>(lead_id==2?.065:.136)))?1.:0.;
	object_point = VERTEX;
	local_normal = NORMAL;
	if(UV.x>80. && lead_id==0)VERTEX=vec3(0.);
	if(lead_id>0 && UV.x>=80.){
		// Keep the torso under the separate jersey, with clearance for
		// the elastic hem and sleeve openings. Preserve the arm sockets.
		// The jeans are the actual contact surface for the new hem.
		// Recess only the upper torso under the separate cotton panel.
		float chest=smoothstep(.845,.993,CUSTOM0.y);
		float shoulder=1.-smoothstep(.02,.15,CUSTOM0.w);
		float underarm=1.-smoothstep(lead_id==2?.069:.148,lead_id==2?.112:.189,CUSTOM0.w);
		float shrink=mix(.014*underarm,.03*chest,shoulder);
		VERTEX-=NORMAL*shrink;
		// Preserve the wrist and elbow pivots while building up the
		// outer forearm and the biceps beneath the moving sleeve.
		float distance_along=CUSTOM0.w;
		float muscle=exp(-pow(abs(distance_along-.199)*16.,2.));
		float forearm=exp(-pow(abs(distance_along-.365)*17.,2.));
		float inside=(1.-smoothstep(-.042,.022,CUSTOM0.z));
		float swell=(lead_id==1?.007:.0038)*muscle*(.82+.18*inside);
		swell+=(lead_id==1?.0058:.0023)*forearm*(.73+.27*smoothstep(1.306,1.35,CUSTOM0.y));
		VERTEX+=NORMAL*swell*smoothstep(.102,.174,distance_along);
		// Looser denim below the thigh, gathered at each boot or sneaker.
		float y=CUSTOM0.y;
		float cuff=lead_id==2?.21:.093;
		float pant_ease=smoothstep(cuff,cuff+.072,y)*(1.-smoothstep(.556,.78,y));
		float bias=CUSTOM0.z*.34+.17*abs(CUSTOM0.x);
		float knee=exp(-pow(abs(y-.44)*10.,2.));
		float ankle=1.-smoothstep(cuff+.034,cuff+.156,y);
		// The larger breaks are sculpted into the denim in Blender.
		float seam=.0015*knee*sin((y-bias)*89.)+.0024*ankle*sin((y+bias)*104.);
		VERTEX+=NORMAL*pant_ease*((lead_id==1?.008:.004)+seam);
	}
	if(lead_id>0 && UV.x==2. && hinge<.0){
		if(lead_id==2 && chest_offset!=.0 && object_point.z<.0){
			// A compact, smooth influence across the front of the knit.
			// Keep the armholes, collar and waist anchored. Print coordinates
			// remain in bind space so the ink stays attached to the cotton.
			vec3 scale=vec3(5.3,6.42,5.88);
			vec3 q=(object_point-vec3(.0,.325,-.173))*scale;
			float arc=max(.0,1.-dot(q,q));
			vec3 step_delta=vec3(.0,chest_offset,chest_offset*.29);
			VERTEX+=step_delta*arc*arc;
			// Inverse transpose of the rank-one displacement gradient.
			vec3 gradient=-4.*arc*q*scale;
			NORMAL=normalize(NORMAL-gradient*dot(NORMAL,step_delta)/(1.+dot(gradient,step_delta)));
		}
		// Keep the new binding with the belt as the torso twists.
		float free_panel=smoothstep(.029,.104,VERTEX.y);
		float loose=(1.-smoothstep(-.048,.288,VERTEX.y))*(.13+.87*free_panel);
		vec2 ray=normalize(VERTEX.xz+.00001);
		// Three fitted Blender states. The lining repeats the radial
		// component and reverses the normal change. The press and the
		// print coordinates stay on the original cut.
		vec4 draw=mix(CUSTOM0,shoulder_draw>.0?CUSTOM1:CUSTOM2,abs(shoulder_draw));
		float response=1.-.22*wetness;
		VERTEX.xz+=ray*draw.x*response;
		NORMAL=normalize(NORMAL+draw.yzw*response);
		float lift=dot(ray,hem_drag.xz);
		float reach=draw_fold(object_point);
		float ripples=textureLod(rumple,panel_folds(object_point,reach),4.).r-.513;
		float weight=compression(object_point);
		// Reel the side seam towards the raised shoulder without drawing
		// cloth back into the rib cage on the opposite side of the body.
		VERTEX.xz+=ray*weight*(.001+.0034*ripples);
		VERTEX.y+=weight*reach*(.004+.016*smoothstep(.043,.17,abs(object_point.x)));
		float gather=loose*loose;
		// Only outward billows at the belt. Pleats compress on the
		// opposite side and open again as the springs settle.
		float ripple=sin(71.*VERTEX.y+2.7*ray.x+1.4*ray.y);
		float knee=mix(knee_lift.x,knee_lift.y,smoothstep(-.072,.072,VERTEX.x));
		float front=knee*smoothstep(.008,.116,-VERTEX.z);
		float rise=front*smoothstep(.12,.94,knee)*(1.-smoothstep(-.062,.185,VERTEX.y));
		float bias=(knee_lift.y-knee_lift.x)*ray.x;
		float pressure=front*exp(-pow(abs(VERTEX.y-.044+.033*bias)*13.,2.));
		VERTEX.y+=rise*(lead_id==1?.034:.031);
		VERTEX.z-=rise*.013;
		// The inside turn is held against the belt in pelvis space.
		VERTEX.y-=.003*(1.-free_panel)*abs(ray.x);
		VERTEX.xz+=ray*pressure*(.008+.004*sin(94.*VERTEX.y+3.*bias));
		NORMAL=normalize(NORMAL-vec3(0.,.31*pressure*cos(94.*VERTEX.y+3.*bias),0.));
		// Diagonal compression follows the active hip. At the side seam
		// the upper mass lags behind a turning shoulder. Leave both the
		// belt and the screen print pinned and limit inward travel.
		float shear=hem_drag.w*ray.x+dot(hem_drag.xz,vec2(-ray.y,ray.x))*.31;
		float height=VERTEX.y+shear*.81+.029*ray.x+.013*ray.y+.019*bias;
		float fold_zone=free_panel*(1.-smoothstep(.137,.24,VERTEX.y));
		float squeeze=fold_zone*(.24+.76*abs(ray.x))*clamp(abs(shear)*68.+pressure,.0,1.);
		float angle=height*107.+.64*sin(52.*height);
		float tuck=.0031*squeeze*(.42+sin(angle));
		// Interpolate the simulated radial displacement. Both lining and
		// outer face share the same stations, including across the seam.
		vec2 radial=cloth_offset(ray);
		float below=radial.x;
		float above=radial.y;
		float rise_weight=smoothstep(.029,.112,object_point.y);
		float panel=mix(below,above,rise_weight)*(1.-smoothstep(.113,.255,object_point.y));
		float billow=panel+rise_weight*(.085*loose*hem_drag.y*ripple+tuck);
		NORMAL=normalize(NORMAL+vec3(.0,(below-above)*14.*rise_weight*(1.-rise_weight),.0));
		NORMAL=normalize(NORMAL-vec3(.0,.33*squeeze*cos(angle),.0));
		VERTEX.xz+=ray*billow+vec2(-ray.y,ray.x)*hem_drag.w*gather;
		VERTEX.y+=gather*(.75*hem_drag.y+.61*abs(lift)+ray.x*hem_drag.w);
		NORMAL=normalize(NORMAL+vec3(.0,loose*(billow*4.-hem_drag.y*12.*cos(71.*VERTEX.y+2.7*ray.x+1.4*ray.y)),.0));
	}
	if(lead_id>0 && UV.x==1. && hinge>.0){
		float loose=1.-smoothstep(.0,.114,UV2.y);
		vec2 direction=normalize(VERTEX.xz+.00001);
		float drag=dot(direction,hem_drag.xz);
		// Ease the lee side out as the arm swings. Limit the return
		// toward the body and keep the shoulder seam fixed.
		float curl=direction.x*hem_drag.w-.4*hem_drag.y;
		float wave=UV2.y*148.+4.*direction.y+curl*42.;
		float crease=loose*min(.0021,abs(curl)*.31);
		float slack=loose*clamp(.31*drag,-.0023,.0072)+crease*(.62+sin(wave));
		NORMAL=normalize(NORMAL-vec3(.0,148.*crease*cos(wave),.0));
		VERTEX.xz+=direction*slack+vec2(-direction.y,direction.x)*hem_drag.w*loose*.26;
		VERTEX.y+=loose*(.37*hem_drag.y+.23*drag);
		NORMAL=normalize(NORMAL+vec3(.0,slack*11.,.0));
	}
	if(lead_id>0 && UV.x==11. && VERTEX.y>-.267){
		// At the centre seam fully follow the belt. On the outside,
		// ease in over the thigh to give the knee its full range.
		float inside=1.-smoothstep(-.98,-.18,UV2.x);
		float w=smoothstep(-.267,mix(-.031,-.121,inside),VERTEX.y);
		vec4 q=normalize(mix(vec4(0.,0.,0.,1.),belt_rotation,w));
		VERTEX+=waist*w+2.*cross(q.xyz,cross(q.xyz,VERTEX)+q.w*VERTEX);
		NORMAL+=2.*cross(q.xyz,cross(q.xyz,NORMAL)+q.w*NORMAL);
	}
	// The upper and lower leather meet 22 mm above the ankle.
	if(lead_id==2 && (UV.x==21. || UV.x==18.) && VERTEX.y<-.226){
		float w=1.-smoothstep(-.373,-.226,VERTEX.y);
		vec4 foot=belt_rotation.w<.0?-belt_rotation:belt_rotation;
		vec4 q=normalize(mix(vec4(.0,.0,.0,1.),foot,w));
		vec3 p=VERTEX+vec3(.0,.396,.0);
		VERTEX+=2.*cross(q.xyz,cross(q.xyz,p)+q.w*p);
		NORMAL+=2.*cross(q.xyz,cross(q.xyz,NORMAL)+q.w*NORMAL);
	}
	gloss = (UV.x == 4.0 || UV.x == 5.0 || (UV.x>=17. && UV.x<18.5)) ? 1.0 : 0.0;
	if (hinge<0. && VERTEX.y<.28){
		float w=1.-smoothstep(.026,.28,VERTEX.y);
		vec4 q=normalize(mix(vec4(0,0,0,1),rotation_at_joint,w));
		VERTEX+=waist*w+2.*cross(q.xyz,cross(q.xyz,VERTEX)+q.w*VERTEX);
		NORMAL+=2.*cross(q.xyz,cross(q.xyz,NORMAL)+q.w*NORMAL);
	}
	if(hinge>.0 && lead_id>0 && (UV.x==17. || UV.x==18. || UV.x==22.) && VERTEX.y<-.41){
		vec4 roll=belt_rotation;
		VERTEX+=2.*cross(roll.xyz,cross(roll.xyz,VERTEX)+roll.w*VERTEX);
		NORMAL+=2.*cross(roll.xyz,cross(roll.xyz,NORMAL)+roll.w*NORMAL);
	}
	if (hinge > 0.0) {
		// Smooth the transition over the elbow and knee. Rotating each
		// section independently maintains volume on the outer bend.
		vec3 pivot = vec3(0.0,-hinge,0.0);
		vec3 delta = VERTEX-pivot;
		float span = hinge*0.322;
		float u = clamp(0.5-0.5*delta.y/span,0.0,1.0);
		vec4 end = rotation_at_joint;
		vec4 q = normalize(mix(vec4(0,0,0,1),end,u));
		vec3 radial = vec3(delta.x, 0.0,delta.z);
		vec3 lower = vec3(0,-1,0);
		lower += 2.0*cross(end.xyz,cross(end.xyz,lower)+end.w*lower);
		vec3 center = lower*(u*u*span + max(0.0,-delta.y-span));
		center.y += (1.0-u)*(1.0-u)*span + max(0.0,delta.y-span);
		VERTEX = pivot+center+radial+2.0*cross(q.xyz,cross(q.xyz,radial)+q.w*radial);
		NORMAL += 2.0*cross(q.xyz,cross(q.xyz,NORMAL)+q.w*NORMAL);
	}
}

float mark(float distance, float aa) {
	return 1.0 - smoothstep(-aa, aa, distance);
}

// A sunset skyline in each mirrored lens. The horizon drifts with the
// view direction while the brushed metal rim holds a sharp reflection.
vec3 mirror_glass(vec3 n, vec3 reflected) {
	float side = sign(object_point.x);
	vec2 p = vec2((object_point.x - 0.054 * side) / 0.047, (object_point.y - 0.117) / 0.025);
	p.x += reflected.x * 0.34;
	p.y += reflected.y * 0.11;
	float horizon = p.y + p.x * p.x * 0.11;
	float aa = clamp(fwidth(horizon) * 0.65, 0.01, 0.4);
	float city = floor((p.x + side) * 6.0);
	float tower = fract(sin(city * 313.4) * 87.11);
	float silhouette = mark(horizon + 0.27 - 0.28 * tower, aa);
	vec3 sky = mix(vec3(1.0, 0.45, 0.26), vec3(0.88, 0.03, 0.41), smoothstep(-0.23, 0.45, horizon));
	sky = mix(sky, vec3(0.25, 0.025, 0.39), smoothstep(0.16, 0.86, horizon));
	vec3 glass = mix(sky, vec3(0.085, 0.018, 0.2), silhouette);
	float streak = p.x + p.y * 0.36 - 0.19;
	float shine = min(abs(streak - 0.39) - 0.073, abs(streak - 0.16) - 0.019);
	glass += vec3(0.61, 0.51, 0.76) * mark(shine, aa) * smoothstep(-0.4, 0.45, p.y);
	return glass * (0.8 + 0.2 * abs(n.z));
}

#include "res://scripts/aviator_glass.gdshaderinc"

// A slanted six with speed wings, printed directly on the curved back.
vec3 insignia(vec3 ink, vec2 at) {
	vec2 p = (at - vec2(0.0, 0.322)) / 0.121;
	p.x -= p.y * 0.20;
	float aa = clamp(fwidth(p.x) * 0.55, 0.006, 0.205);
	vec3 shadow = vec3(0.16, 0.06, 0.25);
	vec3 ivory = vec3(1.0, 0.95, 0.77);
	vec3 peach = vec3(1.0, 0.58, 0.23);
	vec2 wing = vec2(abs(p.x), p.y);
	wing.y -= wing.x * 0.26;
	float feather = max(max(wing.x - 1.48, 0.51 - wing.x), abs(wing.y - 0.05) - 0.1);
	feather = min(feather, max(max(wing.x - 1.27, 0.57 - wing.x), abs(wing.y + 0.21) - 0.084));
	feather = min(feather, max(max(wing.x - 1.05, 0.51 - wing.x), abs(wing.y + 0.43) - 0.066));
	ink = mix(ink, shadow, mark(feather - 0.06, aa));
	ink = mix(ink, ivory, mark(feather, aa));
	float disc = length(p * vec2(1.0, 0.85));
	ink = mix(ink, shadow, mark(disc - 0.755, aa));
	ink = mix(ink, peach, mark(disc - 0.708, aa));
	ink = mix(ink, vec3(0.91, 0.11, 0.36), mark(disc - 0.65, aa));
	ink = mix(ink, shadow, mark(disc - 0.58, aa));
	vec2 q = p - vec2(0.0, -0.177);
	float loop = abs(length(q) - 0.296) - 0.118;
	float arc = abs(length(p - vec2(0.018, 0.18)) - 0.314) - 0.121;
	arc = max(arc, max(0.18 - p.y, 0.101 + p.x * 0.56 - p.y));
	float stem = max(abs(p.x + 0.296) - 0.119, abs(p.y) - 0.196);
	return mix(ink, ivory, mark(min(loop, min(arc, stem)), aa));
}

#include "res://scripts/watch.gdshaderinc"

void fragment() {
	vec3 local=object_point;
	vec2 cut_uv=UV2;
	vec3 color = COLOR.rgb;
	int part = int(UV.x + 0.5);
	vec3 n = normalize(local_normal);
	int tailoring=part>80?part:0;
	if(part>=80){
		// Preserve the printing and textile coordinate systems on the
		// connected Blender topology, including across a bending elbow.
		vec3 p=dress_point.xyz;
		float station=dress_point.w;
		float side=sign(p.x);
		float cuff=lead_id==2?.065:.136;
		local=p-vec3(0.,.874,0.);
		// The jersey is a separate mesh. Continue the jeans above its
		// highest visible fold, including when a lifted thigh pushes it up.
		if(p.y<(lead_id==0?.842:.984)+.004*sin(22.*p.x)){
			part=11;
			local.x-=side*.092;
			cut_uv=vec2(side*local.x/.092,p.z/.086);
			color=vec3(.201,.19,.294);
		}else if(station>.018){
			part=lead_id>0 && station>cuff?(side<0.?19:20):1;
			local=vec3(side*(p.y-1.318),-station,p.z);
			cut_uv=vec2(side*local.x/.068,cuff-station);
			if(part==1)color=vec3(.412,.18,.526);
			else color=vec3(1.);
		}else{
			part=2;
			cut_uv=vec2(local.y+.026*smoothstep(.0,.060,-p.z),p.z/.12);
			color=vec3(.412,.18,.526);
		}
	}
	float occlusion = 1.0;
	float fuzz = 0.0;
	float seam_height=.0;
	
	float pitch=max(length(dFdx(local)),length(dFdy(local)));
	float thread_fade=1.-smoothstep(.0014,.0063,pitch);
	vec3 fibre = textile(local);
	float fold = 0.0;
	bool cloth = part==1 || part==2 || part==7 || part==11 || part==14 || part==16;
	if(cloth) {
		vec2 cloth_xy = vec2(local.x+0.38*local.z,local.y);
		float theta = atan(local.x,local.z+0.00001);
		fold = (part==1 || part==11 || part==2) ? UV.y-1.0 : 0.0;
		if(UV.x>79.){
			float h=local.y;
			float gather=part==2?exp(-abs(h-.034)*9.):exp(-abs(h+.397)*16.);
			float drift=.41*sin(local.x*37.+sin(local.z*23.));
			fold+=gather*(.058*sin(h*116.+drift*6.)+.027*cos(h*285.+drift*4.));
			if(part==2)fold-=.13*(1.-smoothstep(.002,.008,abs(h+.026)));
		}
		fuzz = 0.062+fibre.z*0.035-fold*0.56;
		color *= 0.99+fibre.x*0.58+fold;
		if (part==2 && lead_id==0) {
			float dart = abs(abs(cloth_xy.x-0.38*local.z)-0.13-0.088*local.y);
			float stitch = stitch_line(dart-0.004,local.y);
			color *= 1.0-0.25*mark(dart-0.002,max(0.0006,fwidth(dart)))+stitch*0.38;
			float seam = stitch_line(local.y-0.099,theta*0.18);
			color += vec3(0.40,0.29,0.59)*seam;
		}
	}
	vec3 ivory = vec3(1.0, 0.95, 0.77);
	if ((part == 1 && lead_id==0) || part == 11) {
		float width = clamp(fwidth(cut_uv.y) * 0.45, 0.012, 0.26);
		float outer = smoothstep(.15,.63,cut_uv.x);
		float through = mix(cut_uv.y,(local.z-.001)/.082,smoothstep(-.011,.044,local.y));
		float stripe = mark(abs(abs(through)-.252)-.114,width)*outer;
		if(part==1)stripe*=1.-smoothstep(.062,.073,local.y);
		if (part == 11) {
			// Indigo releases along the raised knee and the outer seam.
			float knee = 1.0-smoothstep(0.032,0.16,abs(local.y+0.395+fibre.x*0.06));
			float wear = knee*smoothstep(0.25,0.87,-cut_uv.y);
			color = mix(color,vec3(0.398,0.401,0.55),0.35*wear);
		}
		color *= 1.0 - 0.21 * smoothstep(0.56, 0.91, abs(cut_uv.y));
		float stitch = mark(abs(abs(abs(through)-.27)-.19)-.013,width)*outer;
		color = mix(color, ivory * (0.87+fibre.x*0.59+fold), stripe);
		color += ivory * stitch * 0.18;
		// Double topstitching at the racing tape. A little puckering
		// catches the sun as the legs twist and the elbows fold.
		float border=abs(abs(through)-.454);
		float welt=outer*mark(border-.023,width);
		float tacking=stitch_line(border*.067,local.y);
		color=mix(color,ivory*.84,outer*tacking*.58);
		seam_height+=.00084*welt;
		if(part==1 && shirt<.5 && lead_id==0){
			// The badge is printed on the outer sleeve, following the arm.
			vec2 base=vec2(-sign(local.x)*local.z,-local.y-.139);
			vec2 cell=base/.148+.5;
			vec2 sample_at=(vec2(local.x>.0?.0:2.,0.)+clamp(cell,.01,.99))/vec2(4.,3.);
			vec4 crest=texture(patches,sample_at);
			float cut=1.-smoothstep(.449,.482,max(abs(cell.x-.5),abs(cell.y-.5)));
			float visible=crest.a*outer*cut;
			color=mix(color,crest.rgb*(.97+.18*fibre.y+fold),visible);
			seam_height+=.0013*visible;
		}
		if(part==11) {
			if(lead_id>0){
				// Brushed indigo and black coated denim share a curved
				// pocket opening and double topstitching along the outseam.
				bool coated=lead_id==2;
				vec3 indigo=coated?vec3(.114,.126,.157):vec3(.152,.201,.294);
				vec3 thread=coated?vec3(.106,.097,.106):vec3(.384,.251,.137);
				float fade=exp(-pow(abs(local.y+.265)*6.,2.))*max(.0,-n.z);
				if(!coated)fade+=.29*exp(-pow(abs(local.y+.05)*8.,2.));
				float panel=local.z-.009-.005*sin(local.y*12.);
				float seam=outer*mark(abs(panel)-.002,pitch+.001);
				float topstitch=outer*stitch_line(abs(panel)-.004,local.y);
				topstitch+=stitch_line(local.y+.734,local.x);
				float rear=smoothstep(.016,.07,local.z);
				float edge_dye=.0;
				if(tailoring==0){
					// Paired chain stitches across the back yoke and down the seat.
					float seat=abs(dress_point.x);
					float yoke=local.y+.009-.19*seat;
					float run=seat+local.z*.23;
					topstitch+=rear*(stitch_line(abs(yoke)-.0028,run)
						+stitch_line(abs(seat-.0045)-.002,local.y));
					seam+=rear*mark(abs(yoke)-.001,pitch+.001);
					// Soft darkening directly underneath the folded-down edges.
					float across=abs(seat-.097);
					float base=local.y+.15-.324*across;
					float edge=max(across-.055,max(-base,local.y+.023));
					edge_dye-=.207*rear*mark(abs(edge)-.003,.006+pitch);
					float u=clamp((seat-.071)/.101,.0,1.);
					float lip=local.y+.01+.016*u+.061*u*u;
					edge_dye-=.283*(1.-rear)*mark(abs(lip+.006)-.009,pitch+.004)*smoothstep(.065,.079,seat);
				}else if(tailoring==81){
					// Turned hem, double needle perimeter and woven maker's tab.
					vec2 pos=UV2*vec2(.103,.118);
					float bound=min(min(pos.x,.103-pos.x),pos.y);
					float run=pos.x+pos.y;
					float lip=.118-pos.y;
					topstitch+=stitch_line(abs(bound-.006)-.0023,run)
						+stitch_line(abs(lip-.009)-.003,pos.x);
					float arc=pos.y-.066-.011*abs(cos(pos.x*30.5));
					topstitch+=.47*stitch_line(abs(arc)-.00174,pos.x);
					edge_dye=.15*mark(abs(bound-.004)-.003,.004+pitch);
					edge_dye+=.18*mark(abs(lip-.006)-.003,.004+pitch);
					edge_dye-=.15*mark(abs(lip-.016)-.001,.003+pitch);
					edge_dye-=.071+.044*sin(814.*run)*thread_fade*mark(bound-.004,pitch);
				}else if(tailoring==82 || tailoring==83){
					vec2 span=tailoring==82?vec2(.119,.015):vec2(.048,.022);
					vec2 pos=UV2*span;
					topstitch+=stitch_line(abs(pos.y-.008)-.0023,pos.x);
					edge_dye=.23*mark(abs(pos.y-.009)-.003,pitch+.003);
					edge_dye-=.24*mark(abs(pos.y-.014)-.001,pitch+.002);
				}else if(tailoring==84){
					vec2 pos=UV2*vec2(.027,.098);
					topstitch+=stitch_line(pos.x-.021,pos.y);
					seam+=mark(pos.x-.004,pitch+.002);
				}
				color=indigo*(.988+fold+fibre.x*.69+(coated?.096:.31)*fade-.42*seam+edge_dye);
				color+=thread*min(.94,topstitch)*(coated?.5:1.);
				if(tailoring==81 && !coated && dress_point.x>.0){
					vec2 d=abs(UV2-vec2(.891,.806));
					float tag=mark(max(d.x*.103-.005,d.y*.118-.008),.00083+pitch);
					float logo=mark(abs(d.x*.103-.0014)-.00054,pitch+.0006);
					color=mix(color,vec3(.569,.084,.088)+vec3(.273,.215,.17)*logo*thread_fade,tag);
				}
				seam_height=.00066*topstitch-.00145*seam+.0024*edge_dye;
				if(coated)fuzz=-.026;
			}
			float bend=local.y+.377+.032*cut_uv.x+.012*sin(cut_uv.x*5.8);
			float crease=sin(bend*186.+1.88*fibre.y)*exp(-bend*bend*176.);
			float rear_fold=crease*smoothstep(.12,.94,cut_uv.y);
			seam_height+=.00115*rear_fold;
			color*=1.+.059*rear_fold;
		}
		occlusion = 0.8 + 0.2 * smoothstep(-0.65, 0.09, n.y);
		if (part == 11) {
			if(lead_id==0)occlusion*=1.-.38*smoothstep(-.19,.0,local.y);
		}
	} else if (part == 2 && lead_id==0) {
		float panel = abs(local.x) - 0.121 - 0.27 * local.y;
		float hem = 1.0 - smoothstep(0.06, 0.18, local.y);
		color = mix(color, vec3(0.19, 0.07, 0.32), smoothstep(-0.003, 0.003, panel));
		color = mix(color, vec3(0.83, 0.11, 0.31), mark(abs(panel) - 0.008, 0.004));
		color *= 1.0 - hem * 0.15;
		if (local.z > 0.0) {
			vec3 embroidery = insignia(color, local.xy);
			float badge = clamp(length(embroidery-color)*4.0, 0.0, 1.0);
			// Raised satin thread runs around the embroidered back patch.
			vec2 hub = (local.xy-vec2(0.0,0.322))/vec2(0.121,0.142);
			hub.x -= hub.y*0.24;
			float radius = length(hub);
			float thread = atan(hub.y,hub.x+0.00001)*133.0;
			float strand = cos(thread) * (1.0 - smoothstep(1.2, 3.0, fwidth(thread)));
			float stitch = stitch_line((radius-0.70)*0.121, atan(hub.y,hub.x+0.00001)*0.091);
			color = embroidery * (1.0 + badge*(0.079*strand*(1.0-smoothstep(0.002,0.005,fwidth(local.x)))+0.16*fibre.y));
			color += vec3(0.41,0.21,0.15)*stitch;
			seam_height+=.0014*badge+.00052*stitch;
			float satin=sin(hub.x*241.+hub.y*143.);
			color*=1.+.082*satin*badge*thread_fade;
			float yoke = local.y + 0.17 * abs(local.x) - 0.477;
			color = mix(color, vec3(0.41, 0.115, 0.56), smoothstep(0.0, 0.015, yoke));
			color = mix(color, ivory, mark(abs(yoke) - 0.009, 0.004));
			color += vec3(0.42,0.24,0.38)*stitch_line(abs(yoke)-0.014,local.x);
		} else if (local.y < 0.397) {
			// Zip pockets follow the cloth into each fold.
			float welt = abs(abs(local.x)-0.055-0.435*local.y);
			float pocket = smoothstep(0.089,0.098,local.y)*(1.0-smoothstep(0.208,0.221,local.y));
			color = mix(color, vec3(0.123,0.067,0.179),pocket*mark(welt-0.009,0.002));
			color += pocket*(vec3(0.14,0.113,0.15)*mark(welt-0.002,0.0016)+vec3(0.165)*stitch_line(welt-0.013,local.y));
			float zipper = abs(local.x);
			float teeth = 0.78 + 0.22 * cos(local.y * 745.0) * (1.0 - smoothstep(0.003, 0.01, fwidth(local.y)));
			color = mix(color, vec3(0.21, 0.046, 0.29), mark(zipper - 0.011, 0.002));
			color = mix(color, ivory * vec3(.94,.824,.713)*teeth, mark(zipper - 0.004, 0.002));
			color += vec3(0.36,0.20,0.33)*stitch_line(zipper-0.014,local.y);
			color = insignia(color,(local.xy-vec2(-0.1,0.341))*vec2(-3.0,3.0)+vec2(0.0,0.322));
		} else {
			float bib = local.y - 0.397 - 1.26 * abs(local.x);
			float depth=.62+.38*smoothstep(.005,.052,bib);
			vec3 cotton=ivory*depth*(.96+fibre.x*.43+fibre.y*.085);
			float neck=local.y-.519-4.76*local.x*local.x;
			float thread=atan(local.x,-local.z+.001)*140.;
			float knit=cos(thread)*(1.-smoothstep(1.,3.,fwidth(thread)));
			float seam=1.-smoothstep(.0004,.0017,abs(neck));
			cotton=mix(cotton,ivory*(.99+.105*knit),smoothstep(-.001,.001,neck));
			cotton*=1.-.23*seam;
			color=mix(color,cotton,smoothstep(-.002,.002,bib));
		}
		float underarm = smoothstep(0.13, 0.195, abs(local.x)) * smoothstep(0.218, 0.322, local.y);
		float collar = smoothstep(0.43, 0.54, local.y) * (1.0 - smoothstep(0.08, 0.15, abs(local.x)));
		occlusion = 1.0 - 0.24 * underarm - 0.31 * collar - 0.20 * smoothstep(0.0, 0.6, -n.y);
	} else if (part == 3) {
		float pores = texture(weave,local.xy*12.0+local.z*3.7).r-0.5;
		color *= 1.0+vec3(0.078,0.12,0.13)*pores;
		occlusion = 1.0 - 0.14 * smoothstep(0.52, 0.63, local.y);
	} else if (part == 4) {
		color *= 0.74 + 0.24 * smoothstep(0.12, 0.55, n.y);
	} else if (part == 5) {
		vec3 ray=(INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		if(lead_id==2 && local.z>.084 && UV.y<.5){
			color=aviator_glass(ray,local);
		}else if(lead_id==2 && local.z>.084){
			// Smoked silver, with a broad moving reflection along the brow.
			float h=clamp((local.y-.080)/.048+.11*ray.y,.0,1.);
			float sky=smoothstep(.02,.94,h);
			float glint=exp(-pow(abs((abs(local.x)-.039)*39.+.27*ray.x+.34*h-.16),2.)*3.);
			color=mix(vec3(.072,.069,.081),vec3(.364,.366,.371),sky);
			color+=vec3(.166,.16,.148)*glint*sky*sky;
		}else{
			color=mirror_glass(n,ray);
		}
	} else if (part == 6) {
		vec3 warm = vec3(0.167, 0.079, 0.032);
		float locks = hair_fibres(cut_uv,local,fibre.y);
		color += warm * smoothstep(0.07, 0.81, n.y);
		color *= locks*locks;
		occlusion = 0.59 + 0.41 * smoothstep(0.065, 0.174, local.y);
	} else if (part == 7 || part == 14) {
		float rib = atan(cut_uv.y, cut_uv.x) * (local.y>.475?142.:63.);
		float weight = local.y>.475?.112:.21;
		color *= .96+weight*cos(rib)*(1.-smoothstep(.92,3.,fwidth(rib)));
		if(local.y>.475)occlusion*=.81+.13*smoothstep(.536,.545,local.y);
	} else if (part == 16) {
		float dist=cut_uv.y;
		float along=cut_uv.x;
		float width=max(.00035,.65*fwidth(dist));
		float rib=cos(along*2030.)*(1.-smoothstep(.0006,.0027,fwidth(along)));
		float across=1.-smoothstep(.31,.69,UV.y);
		color=mix(vec3(.199,.088,.307),color,across)*(.94+.081*rib);
		float piped=mark(abs(dist-.0105)-.002,width);
		float seam=stitch_line(dist-.016,along);
		color=mix(color,vec3(.816,.121,.295)*(.88+.09*rib),piped);
		color+=vec3(.24,.14,.25)*seam;
		float lip=mark(dist-.0039,width);
		float tooth=.89+.16*cos(along*1420.)*(1.-smoothstep(.001,.004,fwidth(along)));
		color=mix(color,ivory*vec3(.89,.78,.67)*tooth,lip);
		occlusion=mix(.78,.99,across)*(1.-.25*smoothstep(.027,.061,dist));
	} else if (part == 13) {
		float pore = texture(weave,vec2(local.z+local.x,local.y)*7.7).r-0.5;
		float warmth = smoothstep(0.015,0.137,-local.y);
		color *= vec3(0.99,0.97,0.956) + vec3(0.093,0.138,0.154)*pore;
		color *= mix(vec3(0.923),vec3(1.072,1.002,0.98),warmth);
	} else if (part == 8) {
		color *= 0.91 + 0.19*cut_uv.y;
	} else if (part == 9) {
		float gap = abs(fract(cut_uv.x * 8.0 + 0.5) - 0.5);
		color *= 0.94 - 0.21 * mark(gap - 0.043, 0.043) * (1.0 - cut_uv.y);
		color *= 1.0 - 0.18 * smoothstep(0.56,1.0,cut_uv.y);
	} else if (part == 10) {
		float tread = smoothstep(0.44, 0.59, fract((local.z + abs(local.x) * 0.4) * 49.0));
		float wear = smoothstep(0.037,0.077,abs(local.x))+smoothstep(0.127,0.199,-local.z);
		color *= 1.0 - wear*(0.064+0.19*fibre.x);
		color *= 1.0-0.31*step(0.44,-n.y)*tread;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 mould=texture(sole_relief,vec2(.5+local.x*8.9,local.z*14.1)).rgb;
		float lugs=(1.-smoothstep(-.86,-.19,n.y))*(1.-smoothstep(.002,.013,pitch));
		color*=1.+lugs*(.52*(mould.b-.61)+.192*(mould.g-.5));
		color*=1.-lugs*.24*(1.-mould.b);
#endif
		color += fibre.z*0.045;
	}
	if(lead_id==0 && (part==2 || part==7) && local.y>.396 && local.z<-.016){
		// The links touch the knit at the bottom, then turn under the lapels.
		float x=abs(local.x);
		float curve=.451+x*(.126+15.16*x);
		float line=(local.y-curve)*inversesqrt(1.+x*x*952.);
		float shade=1.-smoothstep(.001,.009,abs(line));
		occlusion*=1.-.34*shade;
	}
	if (part == 15) {
		float overlay = local.z+0.175-0.79*abs(local.x)-0.5*(local.y+0.024);
		float saddle = local.z-0.043+0.49*abs(local.x);
		float edging = min(overlay,-saddle);
		color = mix(color, vec3(0.342,0.225,0.416),mark(edging,0.003));
		color += vec3(0.37,0.31,0.27)*stitch_line(edging+0.005,local.x+local.z);
		vec2 holes = vec2(local.x+0.005*sin(local.z*186.0),local.z)*102.0;
		float perforated = 1.0-smoothstep(0.19,0.79,length(fwidth(holes)));
		perforated *= smoothstep(0.002,0.011,overlay)*(1.0-smoothstep(-0.137,-0.129,local.z));
		color *= 1.0-0.87*perforated*mark(length(fract(holes)-0.5)-0.17,0.11);
	}
	if(part==19 || part==20){
		float across=atan(local.x,local.z)*.042;
		vec3 field=skin_field(local,float(part)*.278);
		vec2 surface=vec2(across,local.y);
		vec4 skin=texture(arm_skin,surface*7.3);
		vec4 speck=texture(arm_skin,surface*2.58+.37);
		vec3 ridges=(texture(arm_skin,surface*23.36+.229).rgb-.5)*(1.-smoothstep(.00036,.0016,pitch));
		float pore=skin.b-.5+.74*ridges.b;
		float tint=speck.b-.5;
		float elbow=exp(-pow(abs(local.y+.286)*26.,2.));
		float hem=lead_id==1?-.181:-.129;
		float under=1.-smoothstep(.0,.028,hem-local.y);
		float knuckle=smoothstep(.478,.538,-local.y);
		float wrist=exp(-pow(abs(local.y+.517)*94.,2.));
		float crease=exp(-pow(abs(local.y+.282-.045*local.x+sin(across*54.)*.002)*340.,2.))*smoothstep(.018,.037,-local.z);
		float arm=.108*pore+.073*tint-.043*skin.a-.041*crease;
		color*=skin_tint(field,.58);
		NORMAL=apply_skin_relief(VERTEX,NORMAL,field.b+.43*pore);
		occlusion*=1.-under*.318-wrist*.046-knuckle*.024;
		color*=vec3(.966,1.04,1.086)+vec3(.027,-.042,-.056)*elbow;
		float vein=abs(sin(local.y*9.+17.*local.z+1.032));
		color*=vec3(1.028,.963,.926)+arm-.042*vein;
		float tendon=sin(across*76.+local.y*13.+sin(local.y*31.));
		float palm=smoothstep(.265,.454,-local.y)*(1.-smoothstep(.48,.524,-local.y));
		color*=1.+vec3(-.046,.005,.017)*palm*exp(-tendon*tendon*32.);
		// Short, tapered hairs in cylindrical arm coordinates, filtered
		// before individual fibres become smaller than a screen pixel.
		if(lead_id==1){
			vec2 cell=vec2(across*237.,local.y*121.+across*83.);
			vec2 seed=floor(cell);
			vec2 at=fract(cell)-.5;
			float noise=fract(sin(dot(seed,vec2(7.27,21.71)))*755.7);
			float fibre_x=at.x-.38*(noise-.5)+at.y*(noise-.42)+.26*at.y*at.y;
			float strand=(1.-smoothstep(.009,.038+pitch*148.,abs(fibre_x)))
				*(1.-smoothstep(.04,.46,abs(at.y)))*smoothstep(.36,.76,noise);
			strand*=1.-smoothstep(.471,.516,-local.y);
			color*=1.-.24*strand*(1.-smoothstep(.00033,.0015,pitch));
		}
		// Feather to the same colour and roughness as the scanned palm.
		color=mix(color,vec3(.943,.951,.96)+.108*pore,smoothstep(.493,.523,-local.y));
		if(part==19 && lead_id==2){
			float theta=atan(local.z,-local.x);
			vec2 uv=vec2(.5+(theta+.26)*.282,(-local.y-.114)*6.52);
			float tattoo=texture(inkwork,uv).a*smoothstep(.0,.032,uv.y)*(1.-smoothstep(.91,.99,uv.y));
			color=mix(color,color*vec3(.232,.206,.257),tattoo*.85);
		}
	}
	if(lead_id>0 && part==11 && UV.x>=80.){
		// A narrow, soft contact shadow connects the folded edge and denim.
		float hip = clamp(dress_point.x/.179,-1.,1.);
		// Match the binding height in docs/detail/drape.py. The shirt
		// casts one short shadow, leaving the indigo and twill underneath.
		float line = (lead_id==1?.897:.896)+.005*hip+.008*hip*hip
				-.008*smoothstep(.0,.11,-dress_point.z);
		float gap=line-dress_point.y;
		float contact=1.-smoothstep(.0,.022,abs(gap));
		occlusion*=1.-.23*contact;
	}
	if(lead_id>0 && (part==1 || part==2) && shirt<.5){
		bool her=lead_id==2;
		vec3 dye=her?vec3(.102,.108,.153):vec3(.107,.124,.169);
		// The undeformed panel coordinate keeps both lines of stitching
		// parallel to the shaped hem, even while the pelvis twists.
		float edge=part==2?cut_uv.x+.015:cut_uv.y-.013;
		float run=atan(local.x,local.z+.00001)*(part==2?.162:.063);
		float stitches=stitch_line(abs(edge)-.0021,run);
		float welt=1.-smoothstep(.001,.004,abs(edge));
		color=dye*(1.+fibre.x*.88+fold+.47*stitches-.28*welt);
		// Small ripples sit in the troughs of the larger modeled folds.
		float slack=part==2?(1.-smoothstep(.12,.305,local.y)):1.-smoothstep(.0,.134,cut_uv.y);
		float bias=local.y+.021*sin(27.*local.x+local.y*18.)+.118*local.x;
		float pull=sin(233.*bias+.57*sin(59.*run)+.51*fibre.y);
		float ripple=slack*(.65*pull+.35*sin(397.*bias+.71*pull+23.*local.z));
		vec2 bend=part==2?panel_folds(local,draw_fold(local)):vec2(local.x+.79*local.z,local.y+.24*local.x)*2.61;
		vec3 pressed=texture(rumple,bend).rgb-vec3(.513,.0,.499);
		float crush=part==2?.095+.56*compression(local):.31+.34*slack;
		float cloth_relief=crush*(pressed.r+.085*pressed.b);
		seam_height+=.00019*ripple+.00237*cloth_relief;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		// Match the needle count across the front and back seam. Use a
		// continuous gradient across the wrapping cylindrical coordinate.
		float loops = part==2 ? 9. : 4.;
		vec2 knit_uv = vec2(run*loops/((part==2?.162:.063)*TAU),local.y*8.);
		vec3 yarn = texture(knit_tile,knit_uv).rgb-.5;
		seam_height += dot(yarn,vec3(.000155,.000094,.00017));
		color *= 1. + dot(yarn,vec3(.14,.27,.12)) * thread_fade;
#endif
		color*=1.025+.033*ripple+.43*cloth_relief+.063*pressed.b*thread_fade;
		seam_height+=.000078*fibre.z+.00038*stitches-.00045*welt;
		if(part==2){
			float armhole=abs(local.x)-(her?.127:.154)+.43*(local.y-.419);
			float cap=smoothstep(.32,.389,local.y)*(1.-smoothstep(.46,.503,cut_uv.x));
			float seam=cap*(1.-smoothstep(.0009,.0038,abs(armhole)));
			float tacking=cap*stitch_line(armhole+.004,local.y+local.z*.47);
			seam_height+=.00061*tacking-.0013*seam;
			color*=1.-.31*seam+.32*tacking;
			float neck=cut_uv.x-.511;
			float rib=smoothstep(-.001,.003,neck);
			float binding=1.-smoothstep(.0006,.003,abs(neck));
			float side=1.-smoothstep(.001,.0035,abs(local.z-.004));
			float shoulder=smoothstep(.122,.164,abs(local.x))*smoothstep(.197,.324,local.y);
			color*=1.-.264*binding-.23*side+rib*(.12+.073*cos(run*803.)*thread_fade);
			color+=dye*.57*stitch_line(neck+.003,run);
			seam_height+=.001*rib-.00077*side;
			occlusion*=1.-(her?.26:.116)*shoulder-.19*smoothstep(.449,.523,cut_uv.x);
			float height=her?.209:.218;
			float center=her?.320:.304;
			if(her && local.z>0.)center=.156;
			// Follow the vertical arc across the chest, compensating for
			// the steeper panel below the logo on the fitted cut.
			float row=center-local.y;
			if(her && local.z<.0){
				row+=.009*(.69-smoothstep(.204,.322,local.y));
				row-=.011*smoothstep(.364,.458,local.y);
				height=.211;
			}
			vec2 tex=vec2(local.x*sign(local.z),row)/height+.5;
			vec4 logo=texture(screen_print,tex);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
			logo.a=mix(logo.a,smoothstep(.19,.81,logo.a),1.-smoothstep(.005,.024,length(fwidth(tex))));
#endif
			if(UV.x<79. && min(min(tex.x,1.-tex.x),min(tex.y,1.-tex.y))>.0){
				vec3 ink=logo.rgb*(.975+fibre.x*.48+fold+.04*ripple);
				// Fracture the ink along the cloth. As the print recedes
				// retain the letters and mip away the pinholes.
				vec3 weather=texture(rumple,tex*.63+vec2(.21,.14)).rgb;
				float scuff=weather.g*thread_fade;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
				vec3 press=texture(ink_surface,tex*1.74).rgb;
				scuff=clamp(scuff+.56*press.r*thread_fade,.0,.87);
				ink*=1.+thread_fade*dot(press.gb-.5,vec2(.15,.11));
				seam_height+=.000137*logo.a*(press.g-.5)*thread_fade;
#endif
				color=mix(color,ink*(1.+.16*cloth_relief),logo.a*(1.-.73*scuff));
				seam_height+=.00018*logo.a*(1.-scuff);
			}
			// A folded woven tab is sewn into the front hem. Two short
			// ecru bar tacks, a dark rolled edge and three wind stripes.
			vec2 tab=vec2(local.x+(her?.119:.143),edge-.018);
			tab.x+=.13*tab.y;
			float label=1.-smoothstep(.0,.00076+pitch,max(abs(tab.x)-.015,abs(tab.y)-.009));
			label*=smoothstep(.009,.045,-local.z)*(1.-smoothstep(.0019,.006,pitch));
			float tacks=stitch_line(abs(tab.x)-.012,tab.y);
			float breeze=sin((tab.y+tab.x*.145)*1623.);
			float bar=smoothstep(.21,.64,breeze)*(1.-smoothstep(.006,.0085,abs(tab.x)));
			bar*=1.-smoothstep(.004,.0063,abs(tab.y));
			vec3 tag=her?vec3(.656,.091,.211):vec3(.843,.38,.087);
			tag=mix(tag,vec3(.976,.88,.68),clamp(tacks+bar*thread_fade,.0,1.));
			color=mix(color,tag*(.88+fibre.x-.093*abs(tab.y)*101.),label);
			seam_height+=.00072*label;
		}else{
			occlusion*=.866+.134*smoothstep(-.896,-.033,cut_uv.x);
		}
	}
	if(shirt>.5 && (part==1 || part==2)) {
		vec3 dye = shirt<1.5?vec3(.94,.475,.122):shirt<2.5?vec3(.062,.53,.49):vec3(.925,.153,.216);
		float seam = part==2?local.y-.066:local.y+.364;
		float band = smoothstep(.005,.008,abs(seam))*(1.-smoothstep(.015,.019,abs(seam)));
		color = mix(dye,ivory,band)*(.97+fibre.x*.47+fold);
		if(part==2) {
			vec2 at=vec2(local.x*sign(local.z),.316-local.y)/.316+.5;
			vec4 print_colour=texture(transfer,vec2((at.x+shirt-1.)/3.,at.y));
			if(at.x>.01 && at.x<.99 && at.y>.01 && at.y<.99)
				color=mix(color,print_colour.rgb*(.985+fibre.x*.41+fold),print_colour.a);
		}
	}
	if ((cloth || part == 12 || part == 15) ) {
		if(part==11){
			// Inverted wear on the peaks where the dye has rubbed away.
			vec2 line=vec2(local.x+.76*local.z,local.y-.34*abs(local.x)+.2*local.z);
			vec3 press=texture(rumple,line*vec2(1.16,1.88)).rgb;
			float strain=exp(-pow(abs(local.y+.407)*11.,2.));
			strain+=.69*exp(-pow(abs(local.y+.144)*19.,2.));
			if(lead_id>0)strain+=.55*exp(-pow(abs(local.y+.021)*13.,2.));
			strain+=.84*exp(-pow(abs(local.y+.728)*17.,2.));
			float rub=strain*(press.r-.49);
			seam_height+=.0037*rub;
			float fade=lead_id==2?.57:1.;
			color*=1.+fade*(.73*rub+.14*(press.b-.5)*thread_fade);
		}
		vec3 dx=dFdx(VERTEX), dy=dFdy(VERTEX);
		vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
		float area=dot(dx,u);
		vec3 dh=dFdx(seam_height)*u+dFdy(seam_height)*v;
		NORMAL=normalize(NORMAL-dh*sign(area)*thread_fade/max(1e-10,abs(area)));
		vec3 smooth_normal=NORMAL;
		bool coated=lead_id==2 && part==11;
		float relief = dress_surface(local, VERTEX, NORMAL, part == 12 || part == 15 || coated, part != 11);
		if(coated){
			NORMAL=normalize(mix(smooth_normal,NORMAL,.52));
			relief*=.59;
		}
		if(lead_id>0 && (part==1 || part==2)){
			// The cotton jersey and its screen print are finer than the
			// original jacket fabric, particularly over the shoulders.
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
			NORMAL=normalize(mix(smooth_normal,NORMAL,.52));
			relief*=.61;
#else
			NORMAL=normalize(mix(smooth_normal,NORMAL,.313));
			relief*=.42;
#endif
		}
		color *= 0.98 + relief;
		fuzz += relief * 0.16;
	}
	float rim = pow(max(0.0, 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)))), 2.0);
	if(lead_id!=0 && (part==1||part==2)){
		// The upper seam wraps around the shoulder, keeping the cap matte.
		float cap=part==1?smoothstep(-.09,.058,local.y):.0;
		ROUGHNESS=.81;
		fuzz+=.156+.082*cap;
		rim*=.39;
		occlusion*=.915+.085*max(.0,n.y);
	}
	float top = smoothstep(-0.54, 0.76, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	color = art_color(color);
	if(part==19 || part==20)color*=complexion.rgb;
	ALBEDO = color * occlusion * (1.0 - wetness * 0.09);
	EMISSION = ALBEDO * mix(0.026, 0.075, top) + mix(art_color(vec3(0.083, 0.061, 0.124)), art_color(vec3(0.42, 0.29, 0.16)), top) * rim * 0.41;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	if(lead_id>0 && (part==19 || part==20)){
		float response;
		float sun=clamp(gas_sun.w,.0,1.);
		EMISSION=ALBEDO*vec3(.085,.077,.072);
		EMISSION+=skin_light(ALBEDO,NORMAL,VIEW,mat3(VIEW_MATRIX),sun,response);
		EMISSION+=street_reflection(NORMAL,VIEW,mat3(VIEW_MATRIX),sun,wetness)*.61;
		ALBEDO*=response;
	} else if(cloth || part==19 || part==20 || part==13) {
		EMISSION+=street_bounce(ALBEDO,NORMAL,VIEW,mat3(VIEW_MATRIX),cloth?0.:1.,wetness);
		if(lead_id>0){
			float dusk=1.-smoothstep(.03,.9,gas_sun.w);
			float lamp=max(.0,dot(NORMAL,mat3(VIEW_MATRIX)*normalize(vec3(-.86,.42,.34))));
			float window=max(.0,dot(NORMAL,mat3(VIEW_MATRIX)*normalize(vec3(.76,.36,.54))));
			vec3 fill=vec3(1.,.75,.52)*(.12+.25*lamp)+vec3(.57,.68,1.)*.15*window;
			EMISSION+=ALBEDO*fill*(.19+.81*dusk);
			EMISSION+=vec3(1.,.45,.19)*lamp*rim*(.028+.29*dusk);
		}
	}
#endif
	if (part == 13) {
		EMISSION += color * art_color(vec3(0.18,0.11,0.078));
	}
	if (part == 5) {
		EMISSION += color * 0.46;
	}
	ROUGHNESS = mix(0.67+fuzz - wetness * 0.19, 0.19, gloss);
	if (cloth) {
		float crease_rim = pow(max(0.0,1.0-abs(dot(normalize(NORMAL),VIEW))),2.0);
		EMISSION += color*(0.105+fibre.x*0.7)*crease_rim*(1.0-wetness*0.52);
	}
	if(tailoring==85){
		float ridge=1.-smoothstep(.01,.21,abs(UV2.y-.339));
		ALBEDO=art_color(lead_id==2?vec3(.451,.413,.368):vec3(.814,.515,.325))*(1.-.52*ridge);
		METALLIC=.84;
		ROUGHNESS=.321+.253*ridge;
		EMISSION*=.14;
	}
	if(part==21){
		vec2 grain_uv=vec2(local.z+local.x*.62,local.y)*13.;
		float grain=texture(weave,grain_uv).r-.5;
		float relief=dress_surface(local*1.27,VERTEX,NORMAL,true,false);
		float arc=atan(local.x,local.z+.00001)*.065;
		float stitch=0.;
		float seam=0.;
		float polish=0.;
		if(local.y<-.17){
			// Bound top edge, raised instep and the strap around the ankle.
			stitch=stitch_line(local.y+.214,arc)+stitch_line(abs(local.y+.308)-.0073,arc);
			float edge=local.z-.005-.32*max(.0,local.y+.341);
			float side_panel=smoothstep(.022,.043,abs(local.x))*(1.-smoothstep(-.234,-.213,local.y))
				*smoothstep(.013,.018,abs(local.y+.308));
			stitch+=side_panel*stitch_line(abs(edge)-.004,local.y);
			seam=side_panel*(1.-smoothstep(.001,.003,abs(edge)));
		}else if(UV.y>.75){
			// Double needle seam sweeps over the toe and under the quarters.
			float toe=local.z+.14-.018*pow(abs(local.x)*19.,2.);
			float quarter=local.z+.047-.42*local.y;
			float join=min(abs(toe),abs(quarter));
			float outer_hide=smoothstep(-.86,-.12,n.y);
			stitch=stitch_line(join-.0028,local.x+local.y-.031*sign(local.z))*outer_hide;
			seam=(1.-smoothstep(.0005,.0017,join))*outer_hide;
			polish=.5-.5*smoothstep(-.005,.003,toe);
		}
		ALBEDO=art_color(COLOR.rgb)*(.96+.21*grain+.08*rim+.79*relief-.39*seam+.22*polish)
			+art_color(vec3(.234,.157,.09))*stitch;
		EMISSION=ALBEDO*.051;
		ROUGHNESS=.519+.17*grain-.16*wetness+.105*relief+.08*seam-.13*polish;
	}
	if(lead_id>0 && (part==15 || part==12)){
		float k=dot(color,vec3(.299,.587,.114));
		ALBEDO=art_color(lead_id==2?mix(vec3(.675,.624,.588),vec3(.97,.94,.875),k):vec3(.291,.191,.129)*(.75+k));
	}
	if(lead_id>0 && part==7 && local.y<.085 && length(local.xz)>.116){
		ALBEDO=art_color(vec3(.102,.107,.144))*(.79+.42*fibre.x);
		EMISSION=ALBEDO*.05;
	}
	if(part==22){
		// Rolled leather grain with a contrasting waxed thread on both edges.
		float angle=atan(local.x,local.z+.00001);
		float run=angle*.032;
		float tooth=dress_surface(local*2.1,VERTEX,NORMAL,true,false);
		float row=abs(local.y+.49)-.0091;
		float thread=stitch_line(row,run*1.69);
		float watch=1.-step(.0001,abs(UV.y-.0238));
		float line=thread*watch;
		float twist=sin(angle*48.+local.y*1030.)*(1.-smoothstep(.0003,.0017,pitch));
		vec3 dye=COLOR.rgb*(.99+tooth+.091*twist);
		dye+=line*vec3(.38,.29,.2);
		ALBEDO=art_color(dye);
		ROUGHNESS=.497+.13*tooth-wetness*.16;
		EMISSION=ALBEDO*.061;
	}
	if(part==17){
		vec3 spec=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		vec2 dial=local.y<-.41?UV2:vec2(-local.y-.224,local.z)/.0167;
		ALBEDO=art_color(watch_dial(dial,spec));
		EMISSION=ALBEDO*.39;
	}
	if(part==18 && local.y<-.41 && lead_id>0){
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float sky=smoothstep(-.084,.057,ray.y);
		float highlight=pow(max(.0,1.-abs(ray.y-.29-.145*ray.x)),19.);
		float strip=pow(max(.0,1.-abs(dot(ray,normalize(vec3(.57,.79,-.21))))),18.);
		vec3 polish=art_color(COLOR.rgb);
		ALBEDO=polish*.39;
		METALLIC=.81;
		ROUGHNESS=.242+.094*wetness;
		EMISSION=polish*(mix(vec3(.133,.108,.093),vec3(.422,.477,.542),sky)
			+vec3(1.,.875,.69)*highlight+.68*strip);
	}else if (part==4 || part==18) {
		vec3 reflected = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float azimuth = atan(reflected.z,reflected.x+.00001);
		float edge = smoothstep(-.03,.16,reflected.y);
		float skyline = smoothstep(.21,.28,reflected.y+.17*sin(azimuth*6.0)+.05*sin(azimuth*23.0));
		float flash = pow(max(.0,1.0-abs(reflected.y-.34)),18.0);
		vec3 sunset = art_color(vec3(.92,.63,.26));
		if(part==18)sunset=art_color(COLOR.rgb*vec3(1.,.947,.926));
		ALBEDO *= .59+.21*edge+.17*rim;
		EMISSION = sunset*(.092+.28*skyline+.39*flash+.11*rim);
	}
}

void light() {
	float facing = dot(normalize(NORMAL), LIGHT);
	vec3 tone = vec3(0.047 + smoothstep(-0.27, 0.45, facing) * 0.14 + max(facing, 0.0) * 0.80);
	// Skin transmits more of the red light across its terminator. Use
	// the same response as the face rather than the fabric lighting.
	vec3 scatter=vec3(.345,.226,.185);
	tone=mix(tone,.75*max(vec3(.0),(vec3(facing)+scatter)/(1.+scatter)),bare_limb);
	vec3 shine = LIGHT_COLOR * ATTENUATION / 3.14159265;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	DIFFUSE_LIGHT += ALBEDO * shine * tone;
#else
	DIFFUSE_LIGHT += shine * tone;
#endif
	float half_angle = dot(normalize(NORMAL), normalize(LIGHT + VIEW));
	float response = pow(max(0.0, half_angle),mix(19.0,188.0,gloss));
	SPECULAR_LIGHT += shine * response * (0.17 * (1.0 - ROUGHNESS) + gloss * 0.55 + wetness * 0.12);
}
