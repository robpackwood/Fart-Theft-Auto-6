shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://scripts/skin_field.gdshaderinc"
#include "res://scripts/palette.gdshaderinc"

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D dental_layer : filter_linear_mipmap, repeat_disable;
uniform sampler2D smile_light : filter_linear_mipmap, repeat_disable;
uniform sampler2D voice_light : filter_linear_mipmap, repeat_disable;
uniform sampler2D frame_light : filter_linear_mipmap, repeat_disable;
uniform sampler2D head_light : filter_linear_mipmap, repeat_disable;
uniform sampler2D strand_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D iris_structure : filter_linear_mipmap, repeat_enable;
uniform sampler2D lip_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cast_relief : filter_linear_mipmap, repeat_disable;
uniform sampler2D follicles : filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D skin_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D skin_normal : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D skin_specular : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D complexion_detail : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float relief_gain;
uniform float skin_depth;
uniform vec3 skin_gain = vec3(1.);
uniform vec4 performer_skin : source_color = vec4(.79,.55,.43,1.);
uniform vec4 structure;
uniform vec4 resident_tone : source_color = vec4(1.,1.,1.,0.);
uniform float mouth_height=.042;
uniform vec4 nuance=vec4(.0);
uniform float brow_density=1.;
uniform vec4 features = vec4(0.); // eye spacing, brow, nose length, lip width
uniform float soft_brow = 0.;
uniform float silver;
uniform sampler2D irises : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D enamel : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D epidermis : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fibers : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D whiskers : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool crop;
uniform bool fade_cut;
uniform bool bangs;
uniform bool pixie;
uniform vec4 dye : source_color = vec4(0.056, 0.024, 0.016, 1.0);
uniform float phase;
uniform int lead_id=0;
uniform sampler2D player_skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D duo:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float iris_center;
uniform vec2 attention;
uniform float smile;
uniform vec3 reaction; // alarm, wince, rain
uniform float stubble;
uniform float age;
uniform float freckles;
uniform bool cap;
uniform bool curly;
uniform bool coiled;
uniform sampler2D ringlets : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool long_style;
uniform bool tied;
uniform vec3 trailing;
uniform vec3 loose_ends;
uniform vec3 parting_drag;
uniform float sleeve_lift=0.;
uniform mat4 shoulder_frame = mat4(1.);

// Use simulation time for expressions. World motion stops in Photo Mode.
global uniform float gas_portrait_time;
uniform float pose_time = -1.;

float face_clock(float now) {
	return pose_time>=0.?pose_time:(gas_portrait_time<0.?now:gas_portrait_time);
}

#include "res://scripts/portrait_eyes.gdshaderinc"

varying vec3 rest;
varying vec2 portrait_uv;
varying flat int part;
varying float closure;
varying float cavity;
varying float root_depth;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
varying vec2 skin_transport;
varying float skin_curve;

// Each component of the fourth channel holds one signed RGB vector
// encoded as an exact 24-bit integer by the offline head builder.
vec3 normal_change(float code) {
	return (mod(floor(code/vec3(65536.,256.,1.)),256.)-128.)/127.;
}
#endif
varying float expression;
varying vec3 strand_axis;
// RGB is the first angular moment of visibility in view space.
// Alpha is the mean around the fibre, including the back hemisphere.
varying vec4 strand_light;
varying float glint;
varying float filament;
varying float oil;

#include "res://scripts/portrait_pose.gdshaderinc"
#include "res://scripts/portrait_beard.gdshaderinc"
#include "res://scripts/years_fit.gdshaderinc"

uniform float years_fit=.0;

// A smooth blend field in bind space. The lower face, the beard
// follicles, and the mouth lining must follow the same deformation.
void mature_face(vec3 p, inout vec3 at, inout vec3 n){
	float weight=years_fit*smoothstep(.016,.048,p.z)*smoothstep(-.026,.005,p.y);
	weight*=1.-smoothstep(.085,.104,p.y);
	if(weight<=0.)return;
	vec3 side=vec3(sign(p.x)*smoothstep(.0,.008,abs(p.x)),1.,1.);
	vec3 point=vec3(abs(p.x),p.yz)*1000.;
	vec3 displacement=vec3(0.);
	vec3 grad_sum=vec3(0.),tilt=vec3(0.);
	float total=0.;
	for(int i=0;i<11;i++){
		vec4 h=AGE_ANCHOR[i];
		vec3 d=point-h.xyz;
		float inv=1./(dot(d,d)+h.w*h.w);
		float radius=inv*h.w*h.w;
		float influence=radius*radius;
		vec3 delta=(mouth_height>.045?AGE_FEMALE[i]:AGE_MALE[i])*side;
		vec3 grad=-4.*d*side*influence*inv;
		grad_sum+=grad;
		tilt+=grad*dot(n,delta);
		displacement+=delta*influence;
		total+=influence;
	}
	displacement/=total;
	at+=displacement*(.001*weight);
	// First order inverse transpose of the normalized deformation.
	n=normalize(n-(tilt-grad_sum*dot(n,displacement))*(weight/total));
}

#include "res://scripts/portrait_cut.gdshaderinc"
#include "res://scripts/lead_hair.gdshaderinc"
#include "res://scripts/lead_sculpt.gdshaderinc"

// Heartbreaker shares her base rig with two locals. Fit her silhouette in
// bind space after applying expression deltas. Accessories stay on the
// original bridge, temples and crown, including in the car.
void fit_heartbreaker(vec3 p, int region, vec2 uv, vec2 pose, float jaw_delta, inout vec3 v) {
	float x=abs(p.x);
	float front=smoothstep(.04,.083,p.z);
	float joy=smoothstep(.24,.88,pose.x)*(1.-speech.y);
	if(region==0 || region==5) {
		// Keep a little space between the nose and the upper lip when the
		// smile peaks. Drop the lips, oral cavity and jaw as one unit below
		// the philtrum, leaving the glasses, hairline and collar unchanged.
		float lower_face=smoothstep(-.037,.008,p.y)*(1.-smoothstep(.053,.096,p.y));
		float mask=smoothstep(.022,.072,p.z)*(1.-smoothstep(.041,.073,x));
		if(region==5)mask=1.;
		v.y-=(.00355+.00132*joy)*lower_face*mask;
		// Ease the lower smile into the jaw without a pinched corner.
		float lower=front*smoothstep(.006,.035,p.y)*(1.-smoothstep(.058,.071,p.y));
		float mouth=lower*(1.-smoothstep(.023,.046,x))*smoothstep(.07,.089,p.z);
		float outer=smoothstep(.008,.027,x);
		if(region==0)v.x*=1.+(.004+.015*outer*joy)*mouth;
		float gentle=1.-smoothstep(.012,.042,x);
		v.y+=mouth*(.00039*outer-.00051-.00017*gentle);
		v.z-=mouth*(.00211+.00063*outer);
		if(region==5) {
			// Keep both arches behind the lips and centred on the jaw.
			v.z+=.00064*mouth;
		} else {
			// Spread the mouth at the corners, drawing the upper lip up
			// over the side teeth. Keep the dental arch rigid as she speaks.
			// The grin morph already lifts the lip in a full laugh. Limit
			// the extra curl so it cannot roll up past the tooth roots.
			float border=mouth*min(joy,.29)*smoothstep(.71,.733,uv.x)*(1.-smoothstep(.774,.811,uv.x));
			// Inner and outer lip loops overlap on the atlas. Jaw motion
			// identifies which side of the opening each vertex belongs to.
			float upper=1.-smoothstep(.006,.014,-jaw_delta);
			float reveal=mix(.00012,.00168,upper);
			v.y+=border*(reveal*(1.-.78*outer)+.00093*(1.-smoothstep(.0,.009,x)));
			v.y+=.00072*mouth*joy*(1.-upper)*(1.-speech.x);
			// Shape the cupid's bow without moving the incisor line.
			float crest=exp(-pow(abs(p.y-.056)*148.,2.))*mouth;
			v.z-=.0013*crest;
			v.y+=crest*(.00091-.00072*smoothstep(.006,.018,x));
			// Let the lower lip bow down instead of folding into a V.
			v.y+=mouth*joy*(.00047-.0011*smoothstep(.0,.016,x))*(1.-upper);
			// Carry a small lift into both corners, leaving the lip
			// centre free to round or close on consonants.
			float corner=oval(vec2(x,p.y),vec2(.024,.047),vec2(.013,.014));
			float ease=1.-smoothstep(.016,.169,jaw_open);
			v.y+=(.00014+.00084*joy)*front*corner*smoothstep(.025,.32,pose.x)*(1.-speech.y);
			// Meet the inner lip loops as the jaw settles. Relax the seal
			// fully on a vowel or laugh, with both corners still attached.
			float meeting=smoothstep(.754,.761,uv.x)*(1.-smoothstep(.775,.794,uv.x));
			v.y+=mouth*ease*(.00121*meeting+.00047*outer);
			v.y-=mouth*ease*(.00029+.00057*(1.-outer))*upper;
			// Ease the upper lip over the central incisors and soften the V
			// at the bottom of a broad smile. Keep rounded vowels clear.
			float relaxed=mouth*joy*(1.-smoothstep(.0,.16,speech.x));
			float mid=1.-smoothstep(.001,.012,x);
			v.y+=relaxed*((.00052+.00096*mid)*upper+(.00163+.00117*mid)*(1.-upper));
			float arch=oval(vec2(x,p.y),vec2(.0,.048),vec2(.009,.006));
			v.y+=mouth*arch*(.00085+.00034*joy);
			v.y+=mouth*(.048-p.y)*.095*(1.-.68*joy);
			v.y+=mouth*joy*(upper*.00071+.00115*outer*outer);
			// Roll the middle of the upper lip over the incisors, preserving
			// the darker triangles at the two corners of the smile.
			v.y+=mouth*joy*upper*.00057*(1.-smoothstep(.003,.017,x));
			v.z-=mouth*joy*.00137*(1.-outer);
			// Both lip rims follow the same curve at rest. Open across the
			// incisors first, keeping the corners in contact as the jaw drops.
			float quiet=1.-smoothstep(.0,.27,speech.x+speech.y+speech.z);
			float lips=mouth*quiet*(1.-max(reaction.x,effort.w));
			float parting=smoothstep(.012,.096,jaw_open);
			float middle=1.-smoothstep(.0,.018,x);
			float flank=smoothstep(.006,.019,x)*(1.-smoothstep(.021,.028,x));
			float vermilion=1.-smoothstep(.003,.015,abs(p.y-.048));
			float arc=mix(.00094,.00038,parting)*middle+(.00013+.00149*parting)*corner;
			// The jaw begins to pull at the sides before the centre moves.
			// Let the central lip part early, then yield to the full grin.
			float onset=(1.-smoothstep(.056,.141,jaw_open))*(1.-smoothstep(.001,.014,x));
			// Keep the arch open over the side teeth and close the lip rims
			// together at the corners. The cheek already pulls them outward.
			float join_lips=smoothstep(.017,.026,x);
			float top=.00141*middle-.00033*flank-.00094+.00152*onset-.00068*join_lips;
			float bottom=-.00122*(1.-smoothstep(.008,.023,x))-.00052*onset+.00063*join_lips;
			v.y+=lips*vermilion*(arc+parting*mix(bottom,top,upper));
			v.z+=.00032*lips*vermilion*outer;
			// The static contour lives in the Blender keys. Add only
			// the small change of cheek volume as the jaw moves.
			vec2 cheek=(vec2(x,p.y)-vec2(.043,.074))*vec2(41.,48.);
			float apple=front*exp(-dot(cheek,cheek));
			v.y+=.00158*joy*apple;
			v.z+=.00117*joy*apple;
			v.x+=sign(p.x)*.00068*joy*apple;
			float tip_mask=smoothstep(.093,.116,p.z)*(1.-smoothstep(.012,.023,x))*
				smoothstep(.055,.071,p.y)*(1.-smoothstep(.078,.107,p.y));
			v.x*=1.-.013*tip_mask;
			v.z+=.00039*tip_mask;
			v.y-=.00122*tip_mask;
			// Roll the visible edge of the nostril down over its floor.
			float rim=oval(vec2(x,p.y),vec2(.0084,.0735),vec2(.0057,.0051))*front;
			v.y-=.00029*rim;
			v.z+=.00031*rim;
			v.x*=1.-.015*rim;
			v.x*=1.-.009*front*smoothstep(.021,.046,x)*smoothstep(-.006,.016,p.y)*(1.-smoothstep(.035,.075,p.y));
		}
	}
	// The lash roots travel with the eyelid, the free ends curl up and out.
	if(region==1){
		// Seat the globe just behind the outer corners when squinting.
		v.z-=.00051+.00194*smoothstep(.034,.045,x);
	}
	if(region==0 || region==4){
		float lid=front*smoothstep(.017,.029,x)*(1.-smoothstep(.046,.056,x));
		lid*=smoothstep(.094,.107,p.y)*(1.-smoothstep(.118,.126,p.y));
		v.y+=.00009*lid*smoothstep(.027,.047,x);
		v.y+=.00029*lid*joy*(1.-smoothstep(.108,.114,p.y))*(1.-pose.y);
		float curve=oval(vec2(x,p.y),vec2(.03,.116),vec2(.010,.005));
		v.y+=(.00014*lid*smoothstep(.108,.114,p.y)+(.00139+.00039*joy)*curve)*(1.-pose.y);
		if(region==4){
			float lash=smoothstep(.109,.114,p.y)*uv.y;
			v.x+=sign(p.x)*.0025*lash*smoothstep(.019,.045,x);
			v.x+=(uv.x-.5)*.000143*smoothstep(.111,.116,p.y)*(1.-uv.y*.6);
			v.y+=.00228*lash*uv.y*(1.-pose.y);
			// Short lower lashes follow the rim, with pale, tapered ends.
			float fine=uv.y*(1.-smoothstep(.109,.114,p.y));
			v.y+=.00118*fine;
			v.x+=sign(p.x)*.00073*fine;
			v.z+=.0018*lash;
		}
	}
}

void vertex() {
	rest = VERTEX;
	portrait_uv = COLOR.rg + COLOR.ba/255.;
	part = int(UV2.x + 0.5);
	cavity = CUSTOM0.w;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	skin_transport=vec2(CUSTOM1.w,CUSTOM2.w);
	skin_curve=CUSTOM3.w;
#endif
	vec3 pose=vec3(0.);
	// Hair uses the first custom channel for strand tangents, never for eyelids.
	if(part!=3 && part!=6 && part!=8 && part!=9 && part!=10)pose=act(part,UV2.y,rest,CUSTOM0.xyz,CUSTOM1.xyz,CUSTOM2.xyz,face_clock(TIME),VERTEX);
	expression=pose.x;
	closure=pose.y;
	jaw_open=pose.z;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	if(part==0 && CUSTOM3.x>0.) {
		// Broaden the turn below the lower lid before adding the blink.
		// A very sharp change in the scan catches a stripe of sky light.
		if(lead_id==2){
			vec2 q=vec2(abs(rest.x),rest.y);
			float slope=oval(q,vec2(.026,.0945),vec2(.019,.008));
			float area=smoothstep(.074,.093,rest.z)*smoothstep(.0,.65,NORMAL.z);
			vec3 gentle=normalize(vec3(sign(rest.x)*.21,.346,1.));
			NORMAL=normalize(mix(NORMAL,gentle,.65*slope*area));
		}
		// The blink, smile and jaw all change the direction of the skin
		// under the light. Keep the upper face still during speech.
		float jaw=max(reaction.x,jaw_open*(1.-smoothstep(.057,.09,rest.y)));
		vec3 change=normal_change(CUSTOM3.x)*closure+normal_change(CUSTOM3.y)*expression
			+normal_change(CUSTOM3.z)*jaw;
		NORMAL=normalize(NORMAL+change*min(.71,.48/max(.001,length(change))));
	}
	if(part==5 && UV2.y>3.5){
		// Raise the front of the tongue on articulated vowels. The back
		// stays on the jaw morph and the tip stays behind the incisors.
		float vowel=smoothstep(.11,.51,speech.x)*(1.-.65*speech.y);
		float tip=smoothstep(.13,.86,UV.y)*(1.-smoothstep(.009,.018,abs(rest.x)));
		VERTEX.y+=.0048*tip*vowel;
		VERTEX.z+=.0036*tip*vowel;
	}
#endif
	bool short_root=lead_id>0 && (part==8 || part==9) && CUSTOM0.w>1.5;
	if(short_root){
		// Already projected onto the fitted forehead. Keep the root fixed
		// during turns and tuck it into the skin before the groom retires.
		float retreat=smoothstep(1.95,3.82,length(MODELVIEW_MATRIX[3].xyz));
		VERTEX-=NORMAL*(.006*retreat+.00073*reaction.z*UV.y);
	} else if (part==3 || part==6 || part==8 || part==10) {
		if (bangs || fade_cut || curly || tied) {
			float crown=smoothstep(.121,.229,rest.y);
			float high=smoothstep(.027,.11,rest.z);
			float lift=crown*(1.-reaction.z*.4)*.006*features.z;
			VERTEX.y+=lift-.0031*reaction.z*crown;
			VERTEX.x+=.004*crown*features.y;
			float parting=(.004+.009*structure.z)*smoothstep(.02,.09,rest.z);
			VERTEX.x+=parting*crown;
			if(bangs){
				// Break up the round silhouette. Keep movement small near
				// the brow where the short, tapered tufts meet the skin.
				float edge=high*(1.-smoothstep(.128,.202,rest.y));
				float bridge=smoothstep(.136,.187,rest.y);
				float fullness=bridge*(.46+.54*high);
				float sweep=pixie?-1.:1.;
				float temple=smoothstep(.038,.076,abs(rest.x));
				float division=rest.x*sweep-.024-.17*(rest.y-.18)+.009*features.z;
				float split=1.-smoothstep(.0,.014,abs(division));
				float wave=sin(rest.x*167.+rest.z*53.+rest.y*92.);
				VERTEX.y+=.0041*features.x*edge;
				VERTEX.y+=fullness*((pixie?-.006:-.012)-.0046*split*high+.0021*wave);
				VERTEX.y+=.0065*rest.x*7.*sweep*edge;
				VERTEX.x-=sign(rest.x)*temple*bridge*(pixie?.0031:.0061);
				VERTEX.x-=sweep*(.004+.006*features.w)*fullness*high;
				VERTEX.z-=high*bridge*(.003+.006*split+.0016*wave);
				if(coiled){
					float tuft=sin(rest.x*474.+rest.z*851.)*cos(rest.y*572.-rest.x*427.);
					VERTEX+=NORMAL*(.00057+.00326*tuft)*bridge;
					VERTEX.y-=.0056*bridge;
				}else if(!pixie){
					// The short cut follows the skull at the sides and
					// falls across one temple at the front.
					float arc=smoothstep(.146,.18,rest.y);
					float loft=high*arc*(1.-smoothstep(.191,.237,rest.y));
					float side=smoothstep(-.04,.034,rest.x);
					VERTEX.y+=loft*(.012*side-.008-.005*split);
					VERTEX.x-=.009*loft;
					VERTEX.x*=1.-.05*temple*arc;
					VERTEX.z-=.003*loft;
				}
			}
			if(part==8 && CUSTOM0.w>2.5){
				// Tiny new wisps have much less clearance than the longer
				// strands. Settle the root despite per-person cut variation.
				float tip=smoothstep(.29,1.,UV.y);
				VERTEX=mix(VERTEX,rest,tip*.92);
				float flutter=sin(face_clock(TIME)*2.7+phase*6.+rest.x*102.);
				VERTEX.x+=.00068*tip*flutter*(1.-reaction.z);
			}
			if(part==8){
				// Retract the projecting ends before the groom leaves the
				// camera range. The base cut remains at every distance.
				float far_amount=smoothstep(3.48,5.68,length(MODELVIEW_MATRIX[3].xyz));
				VERTEX-=NORMAL*(.016*far_amount+.0021*UV.y*reaction.z);
			}
		}
		if (cap) {
			float under = smoothstep(0.126,0.17,rest.y);
			VERTEX.xz *= 1.0-0.15*under;
			VERTEX.y -= max(0.0,VERTEX.y-0.128)*0.36;
		}
		float wind = sin(2.05*face_clock(TIME) + rest.z*19.0 + phase*3.9);
		if (long_style) {
			if(!tied){
				float weight=smoothstep(.076,.199,rest.y);
				if(part==8)VERTEX-=NORMAL*.0138*smoothstep(3.49,5.81,length(MODELVIEW_MATRIX[3].xyz));
				VERTEX.y-=weight*reaction.z*.004;
				VERTEX.z+=.0017*sin(2.1*face_clock(TIME)+rest.x*31.+rest.y*9.)*(1.-weight);
			}
			float length_mask=1.0-smoothstep(-.129,tied?.143:.094,rest.y);
			float roots=length_mask*length_mask*(tied?1.0:.88);
			bool forward_lock=CUSTOM0.w<0.;
			if(!forward_lock)roots*=smoothstep(.023,.087,-rest.z);
			float gust=.89+.19*wind+.09*sin(face_clock(TIME)*3.1+rest.x*36.0-rest.y*23.0);
			float flex=smoothstep(.052,.202,-rest.y);
			vec3 travel=mix(trailing,loose_ends,flex)*roots*gust*(1.0-.38*reaction.z);
			// Split the curtain across the part. Keep the roots pinned and
			// vary the bend continuously across neighbouring guide ribbons.
			if(lead_id==2){
				float section=smoothstep(-.059,.061,rest.x)-.5;
				float soft_tip=part==8?smoothstep(.36,1.,UV.y):.0;
				travel+=parting_drag*section*roots*(.67+.33*flex);
				travel+=.0026*soft_tip*roots*vec3(wind,.2*wind,-.61*wind);
			}
			if(forward_lock){
				// Sweep the temple section behind the shoulder. The roots
				// follow her head while the ends follow her upper back.
				float contact=1.-smoothstep(-.091,.092,rest.y);
				// The two falls emerge from under the swept cap, with a
				// long transition into the shoulder-bound guide. Their
				// exposed roots used to end squarely across the temple.
				if(lead_id==2){
					float rear=step(-1.5,CUSTOM0.w);
					float spread=.041*sin(19.37*UV2.y);
					float root=1.-smoothstep(.018,.285+spread+.073*rear,UV.y);
					float fold=1.-smoothstep(.036,.089,rest.z);
					float layer=mix(.87,1.,fold);
					VERTEX.x+=(.021+.017*rear)*root*layer;
					VERTEX.y-=.0098*root;
					VERTEX.z-=.0074*root;
					// Permanent rear strands slide behind the front wave.
					// Keep loose tips clear of the temples and sunglass arm.
					float tucked=rear*smoothstep(.071,.217,UV.y)*(1.-smoothstep(.221,.413,UV.y));
					VERTEX.z-=.021*tucked;
				}
				vec3 relaxed=rest;
				// Vary the sweep down the back across the lock. Keep
				// a few shallow strands over the shoulder at the turn.
				float wave=sin(55.*rest.x+13.*rest.y);
				bool on_shirt=lead_id==2 && CUSTOM0.w< -1.5;
				if(on_shirt){
					// Let the new shoulder locks follow the sleeve on reach.
					// The shirt limits backward travel as they swing.
					relaxed.z+=contact*(-.026+.016*sleeve_lift+.011*wave);
					relaxed.x-=contact*(.014+.009*sleeve_lift-.009*wave);
					relaxed.y+=contact*(.026*sleeve_lift+.011*(1.-wave));
				}else{
					relaxed.z-=(.329+.018*wave)*contact;
					relaxed.y-=.018*contact*(1.-wave);
					relaxed.x+=contact*(.024+.013*sin(36.*rest.y+21.*rest.x));
					relaxed.z-=.022*contact*sleeve_lift;
				}
				vec3 supported=(shoulder_frame*vec4(relaxed,1.)).xyz;
				float attachment=1.-smoothstep(-.067,.099,rest.y);
				VERTEX+=mix(vec3(.0),supported-rest,attachment);
				NORMAL=normalize(mix(NORMAL,mat3(shoulder_frame)*NORMAL,attachment));
				travel.z=max(travel.z,-.005);
				travel.x+=min(.0,loose_ends.z)*flex*.52;
			}
			travel.y+=length(travel.xz)*.19;
			VERTEX+=travel;
			NORMAL=normalize(NORMAL+vec3(.0,dot(travel.xz,NORMAL.xz)*4.2,.0));
		}
		if (part==8) {
			float tip=UV.y*UV.y;
			float flutter=sin(4.12*face_clock(TIME)+5.7*UV2.y-3.9*UV.y);
			if (lead_id==2 && !tied && CUSTOM0.w> -1.5) {
				float taper=tip*tip*(1.-smoothstep(-.026,.056,rest.y));
				VERTEX.y-=taper*(.015+.026*UV2.y);
				VERTEX.z-=taper*(.009+.013*UV2.y);
			}
			VERTEX.x+=.00074*wind*tip;
			if(lead_id==2 && !cap) {
				float loose=tip*(1.-.76*reaction.z)*smoothstep(.023,.17,-rest.y);
				VERTEX.xz+=loose*vec2(.0035*flutter,.0019*wind)*(.39+.61*UV2.y);
			}
		}
		if (part==6) { VERTEX.x += 0.0016*wind*UV.y*UV.y; }
	} else if(part==9) {
		float far_amount=smoothstep(3.5,5.6,length(MODELVIEW_MATRIX[3].xyz));
		float weight=UV.y*UV.y;
		VERTEX.x+=.0009*weight*sin(1.91*face_clock(TIME)+UV2.y*4.);
		VERTEX-=NORMAL*(.013*far_amount+.0019*reaction.z*weight);
		if(cap){
			float pack=smoothstep(.126,.17,rest.y);
			VERTEX.xz*=1.-.15*pack;
			VERTEX.y-=max(.0,VERTEX.y-.128)*.36;
		}
	}
	// Shape the lower throat into the shirt instead of a straight cylinder.
	// Keep all fine hairs in the same space as the moving skin.
	float collar = (part==0?1.:0.)*(1.-smoothstep(-.044,.019,rest.y))*(1.-smoothstep(.028,.068,rest.z));
	// The lowest scan ring flares out over the shoulders. Draw it
	// inside the knit so a glance cannot pull skin through the collar.
	float tuck=collar*(1.-smoothstep(-.101,-.043,rest.y));
	VERTEX.x *= 1.+.112*collar-.51*tuck;
	VERTEX.z += .004*collar+(.003-.48*rest.z)*tuck;
	VERTEX.y -= .006*tuck;
	// The residents' lower collars expose more of the throat. Keep the
	// bottom ring under the opening through a full glance or a nod.
	if(lead_id==0 && resident_tone.a>.5 && part==0){
		VERTEX.y -= .026*tuck;
		// Widen the base of the neck under the jaw, fading to the
		// existing collar radius at the shirt and below the neckline.
		float throat=smoothstep(-.089,-.037,rest.y)*(1.-smoothstep(.0,.037,rest.y));
		VERTEX.x*=1.+.102*throat*(1.-smoothstep(.048,.073,rest.z));
	}
	// The players' crew necks sit high. Fold the last ring under
	// the ribbing even at the upward pitch of a jump.
	if(lead_id>0 && part==0){
		float seam=1.-smoothstep(-.075,-.01,rest.y);
		VERTEX.x*=1.-.25*seam;
		VERTEX.z=mix(VERTEX.z,.009,seam*.55);
	}
	if (crop && lead_id!=1) {
		float cheek = smoothstep(-.017,.018,rest.y)*(1.-smoothstep(.044,.096,rest.y))*smoothstep(.013,.061,rest.z);
		VERTEX.x *= 1.+.053*cheek;
		VERTEX.z += .0027*cheek;
		if (rest.y>.127){
			VERTEX+=haircut(rest,part==6?UV.y*UV.y:0.,reaction.z);
			float crown=smoothstep(.148,.236,rest.y);
			VERTEX.y+=.0087*cut_lift*crown-.011*recession*crown;
			VERTEX.x+=.006*nuance.y*crown;
			VERTEX.z+=.005*cut_lift*crown;
		}
	}
	// Apply the same low-frequency bone proportions to teeth, skin,
	// eyebrows and fine hair. The eye sockets retain their full clearance.
	if (part==0 || part==7 || part==5) {
		float face=smoothstep(.017,.071,rest.z);
		float lower=(1.-smoothstep(.046,.098,rest.y))*smoothstep(-.031,.002,rest.y);
		// Leave the lobes and the temples on their accessory anchors.
		float ear_fit=smoothstep(.016,.043,rest.z);
		lower*=ear_fit;
		float cheek=ear_fit*smoothstep(.031,.061,abs(rest.x))*(1.-smoothstep(.077,.108,rest.y))*smoothstep(.019,.069,rest.y);
		float bridge=smoothstep(.061,.076,rest.y)*(1.-smoothstep(.079,.113,rest.y))*(1.-smoothstep(.008,.025,abs(rest.x)))*face;
		float chin=(1.-smoothstep(.008,.05,rest.y))*lower*face;
		float resident=lead_id==0 && resident_tone.a>.5?1.:0.;
		if(resident>.5 && years_fit>.001)mature_face(rest,VERTEX,NORMAL);
		// The fitted cheek is already full. Avoid adding the generic
		// jaw width twice where the two falloffs meet under a smile.
		float young=resident*(long_style && !tied?1.:0.);
		float width=lower*(structure.x*(.104-.043*resident)+.036*resident);
		width+=cheek*structure.y*(.052-.019*resident);
		VERTEX.x*=1.+width*(1.-.78*young)+bridge*structure.z*.066;
		VERTEX.z+=.0037*cheek*structure.y*(1.-.6*young)+.0046*structure.z*bridge+.0043*chin*structure.w;
		VERTEX.y-=.0053*chin*structure.w;
	}
	if(lead_id==0 && part!=3 && part!=6 && part!=8 && part!=9 && part!=10){
		float x=abs(rest.x);
		float front=smoothstep(.044,.08,rest.z);
		float orbit=front*smoothstep(.002,.018,x)*(1.-smoothstep(.044,.067,x))
			*smoothstep(.078,.099,rest.y)*(1.-smoothstep(.133,.153,rest.y));
		VERTEX.x+=sign(rest.x)*.0023*features.x*orbit;
		float arch=smoothstep(.116,.124,rest.y)*(1.-smoothstep(.131,.144,rest.y));
		float outer=smoothstep(.017,.046,x);
		VERTEX.y+=orbit*arch*(.0026*features.y+.0018*features.w*(outer-.4));
		VERTEX.y+=orbit*.0013*features.z*(outer-.37);
		float nose=front*(1.-smoothstep(.01,.027,x))*smoothstep(.042,.064,rest.y)
				*(1.-smoothstep(.076,.113,rest.y));
		VERTEX.y+=.0027*features.z*nose;
		float lips=front*(1.-smoothstep(.021,.048,x))*(1.-smoothstep(.01,.031,abs(rest.y-mouth_height)));
		VERTEX.x*=1.+(.076*features.w+.087*resident_tone.a)*lips;
		if(part==5 && long_style && !tied){
			// Keep the arches behind the lips on the fitted long cut.
			VERTEX.y-=.0029;
			VERTEX.z-=.0017;
		}
		// Give the lips a separate projection and a gently asymmetric bow.
		// Keep the tooth arches firmly behind the inner lip surface.
		float fold=smoothstep(.011,.024,x);
		VERTEX.z+=(.0012*nuance.z-.002*fold)*lips;
		if(part==0 || part==7){
			float skin=lips*smoothstep(.085,.093,rest.z);
			VERTEX.y+=(rest.y-mouth_height)*.173*nuance.x*skin;
			VERTEX.y+=.00072*skin*(1.-smoothstep(.0,.011,abs(x-.005)))*nuance.z;
			VERTEX.x+=.00127*nuance.w*skin;
			float pad=smoothstep(.007,.047,rest.y)*(1.-smoothstep(.066,.104,rest.y))
				*smoothstep(.012,.046,x)*smoothstep(.032,.068,rest.z);
			float fitted=long_style && !tied?1.:0.;
			VERTEX.z+=pad*(.0021*nuance.y-.00116*fitted);
			VERTEX.x*=1.+pad*(.006+.017*nuance.y-.026*fitted);
			if(fitted>.0){
				float lower=smoothstep(-.021,.012,rest.y)*(1.-smoothstep(.053,.087,rest.y));
				float cheek=oval(vec2(x,rest.y),vec2(.052,.077),vec2(.027,.025))*front;
				VERTEX.x-=sign(rest.x)*.00287*cheek;
				VERTEX.z-=.0034*cheek;
				VERTEX.y-=.0029*front*lower;
				VERTEX.z-=.0017*skin;
			}
			float tip=smoothstep(.079,.103,rest.z)*nose;
			VERTEX.x*=1.+.116*nuance.w*tip;
			VERTEX.z+=.0016*tip*nuance.x;
		}
		if(part==2){
			VERTEX.y+=(.126-rest.y)*(.26*soft_brow+.13);
			VERTEX.y+=.0012*nuance.y*outer;
		}
		VERTEX.y+=.00175*features.y*lips*smoothstep(.009,.027,x);
	}
	if(part==7 && resident_tone.a>.5){
		grow_beard(rest,NORMAL,UV,UV2.y,length(MODELVIEW_MATRIX[3].xyz),VERTEX);
	}
	if(part==2 && lead_id==0){
		// Each tapered brow hair carries one seed along the whole ribbon.
		float outer=smoothstep(.029,.052,abs(rest.x));
		float whisk=fract(UV2.y*31.73+.17)-.5;
		float taper=1.-.45*outer;
		float comb=(.0061*whisk+.0039*(UV2.y-.5))*taper;
		comb+=UV.y*(.0017-.0029*outer);
		VERTEX.y+=comb*(.78+.21*nuance.z);
		VERTEX.z+=.00016+.16*comb;
	}
	if(part==4 && lead_id==1){
		// Lift the tips off the upper lid. Lower lashes angle out along
		// the rim and follow the cheek instead of pointing straight down.
		float top=smoothstep(.109,.112,rest.y);
		float roll=UV.y*UV.y;
		float sweep=UV.y*smoothstep(.021,.041,abs(rest.x));
		VERTEX.y+=UV.y*(.00073-.00018*UV2.y)*(1.-top);
		VERTEX.y+=roll*(.00069+.00026*UV2.y)*top*(1.-closure);
		VERTEX.x+=sign(rest.x)*sweep*(.00096-.00028*UV2.y);
		VERTEX.z+=.00036*UV.y;
	}
	if(lead_id!=2 && part==0 && rest.y<.067 && rest.y>.019 && rest.z>.08){
		// Bring the lower vermilion up to the upper lip at rest.
		float seal=smoothstep(.757,.774,UV.x)*(1.-smoothstep(.776,.796,UV.x));
		seal*=1.-smoothstep(.0,.019,abs(rest.x));
		VERTEX.y+=(lead_id==1?.000978:.000831)*seal*(1.-smoothstep(.0,.104,jaw_open));
	}
	if(lead_id==1){
		VERTEX.y-=.001*smoothstep(.135,.225,rest.y);
		fit_finger(rest,part,pose.xy,VERTEX,NORMAL);
		if(part==5 && UV2.y>.5 && UV2.y<2.5){
			// Flatten the bite with slightly rounded corners, and keep
			// the contacts closed as the jaw rotates in speech.
			float incisal=1.-smoothstep(.0,.32,UV.y);
			float edge=2.*UV.x-1.;
			float front=1.-smoothstep(.013,.022,abs(rest.x));
			float touch=incisal*(.00041+.00028*(1.-front));
			VERTEX.x+=sign(rest.x)*edge*touch;
			VERTEX.y-=(UV2.y<1.5?1.:-1.)*incisal*(.00045+.00021*(1.-front))*edge*edge;
		}
	}
	if(lead_id==2){
		fit_heartbreaker(rest,part,UV,pose.xy,CUSTOM2.y,VERTEX);
		if(part==5 && UV2.y>.5 && UV2.y<2.5){
			// Dental UV.y runs from incisal edge to gum. Shorten the
			// crowns from that edge, keeping the roots behind the lips.
			VERTEX.x*=mix(.909,.944,smoothstep(.012,.025,abs(rest.x)));
			float tip=1.-clamp(UV.y,0.,1.);
			VERTEX.y+=tip*(UV2.y<1.5?.0013:-.00081);
			// Meet the bevels at the central contacts just above the bite.
			// Keep the outer span, tooth height and jaw motion unchanged.
			float joint=(UV.x-.5)*2.;
			float central=1.-smoothstep(.009,.017,abs(rest.x));
			// The inner borders of the central incisors cross the midline
			// just above the tips. Skip the outward offset at that seam.
			float bevel=UV2.y<1.5?smoothstep(.00005,.00026,abs(rest.x)):1.;
			VERTEX.x+=sign(rest.x)*joint*(.00034+.00012*central)*tip*tip*bevel;
			if(UV2.y<1.5){
				// The dental arch curves upward at the canines. Round
				// the two corners of each upper incisor at the bite.
				VERTEX.y+=.00058*(1.-central)+.00045+.00185*tip;
				VERTEX.x*=smoothstep(.00006,.00041,abs(rest.x));
			}
		}
	}
	if(lead_id>0 && part==0){
		// The upper and lower lip meet in bind space. Use the jaw
		// attachment to distinguish them even on duplicated UV seams.
		float x=abs(rest.x);
		float lower=smoothstep(.005,.016,-CUSTOM2.y);
		float lips=smoothstep(.068,.09,rest.z)*(1.-smoothstep(.022,.034,x));
		lips*=1.-smoothstep(.006,.017,abs(rest.y-.048));
		float centre=1.-smoothstep(.0,.016,x);
		float release=smoothstep(.012,.137,jaw_open);
		float laughter=effort.z*(1.-smoothstep(.0,.28,speech.x+speech.y));
		if(lead_id==2){
			// Round the middle of the lower lip into the flatter section
			// over the lateral incisors. Hold the lip seal during a pause.
			float rise=.00031+.00135*centre;
			VERTEX.y+=lips*release*lower*rise*(.71+.29*laughter);
			VERTEX.y+=lips*release*(1.-lower)*(.00042*centre*laughter+.00086*speech.x);
			VERTEX.y+=lips*release*lower*(.00034*centre-.00044*smoothstep(.009,.019,x));
			VERTEX.z+=lips*(.00065+.00077*lower)*centre;
		}else{
			float notch=smoothstep(.002,.013,x);
			VERTEX.y+=lips*release*(.00076*centre-.00069*notch*(1.-lower));
			VERTEX.y+=lips*(1.-release)*.00068*notch*lower;
			VERTEX.y+=lips*lower*notch*.00049*(1.-smoothstep(.37,.58,laughter));
			VERTEX.z+=lips*(.00093-.00042*lower)*centre;
		}
	}
	if(lead_id>0 && part==5 && UV2.y>1.5){
		// The tongue lifts toward the palate on a spoken vowel. A
		// rounded mouth holds it back. Laughter leaves the jaw free.
		float vowel=smoothstep(.21,.67,speech.x)*(1.-.76*speech.y);
		float front=1.-smoothstep(.007,.024,abs(rest.x));
		if(UV2.y>3.5){
			VERTEX.y+=(lead_id==2?.0071:.0031)*vowel*front;
			VERTEX.z+=.00196*vowel*front;
		}else if(UV2.y<2.5){
			VERTEX.y+=(lead_id==2?.0062:.0041)*vowel*front;
		}
	}
	if(lead_id>0 && part==5 && UV2.y>.5 && UV2.y<1.5){
		// Small differences in length at the lateral and central
		// incisors. Roll both corners back toward the gum.
		float edge=1.-smoothstep(.0,.36,UV.y);
		float bevel=pow(abs(2.*UV.x-1.),2.);
		float lateral=smoothstep(.006,.011,abs(rest.x))*(1.-smoothstep(.013,.019,abs(rest.x)));
		float step_height=.00023*lateral+.00011*smoothstep(.0,.005,rest.x);
		step_height-=.00027*smoothstep(.007,.018,abs(rest.x));
		VERTEX.y+=edge*(step_height+.00036*bevel-(lead_id==1?.00064:.00067));
		VERTEX.z-=edge*bevel*.00034;
	}
	if(lead_id>0 && !short_root && !((part==3 || part==8) && CUSTOM0.w<0.))fit_lead_hair(rest,part,UV,VERTEX,NORMAL);
	facial_planes(rest,part,expression,VERTEX,NORMAL);
	// Pull the front of the dense cut just above the rows of fine
	// roots. Work after comb and wind offsets so no edge floats loose.
	root_depth=.03;
	if(lead_id==2 && (part==3 || part==8) && !short_root && !cap && CUSTOM0.w>=.0){
		float front=smoothstep(.067,.091,VERTEX.z)*(1.-smoothstep(.036,.061,abs(VERTEX.x)));
		float hair_edge=brow_fringe(VERTEX);
		float base=front*(1.-smoothstep(.0,.019,abs(hair_edge)));
		VERTEX.y+=.00158*base;
		VERTEX.z-=.00191*base;
		root_depth=mix(.03,brow_fringe(VERTEX),front);
	}
	// The backing behind residents' molars is a separate curved mesh.
	// Keep its low corners inside narrow jaws through speech and laughter.
	if(lead_id==0 && part==5 && UV2.y>2.5 && UV2.y<3.5){
		float lower_edge=1.-smoothstep(.0,.39,UV.y);
		float tuck_corner=smoothstep(.011,.03,abs(rest.x))*lower_edge;
		VERTEX.x*=1.-.36*tuck_corner;
		VERTEX.y+=.0049*tuck_corner;
		VERTEX.z-=.0054*lower_edge;
	}
	// The dark rear wall must cover the full width of both smiles. Turn
	// its ends forward behind the molars for views across an open mouth.
	if(lead_id>0 && part==5 && UV2.y>2.5 && UV2.y<3.5){
		float curve=smoothstep(.009,.031,abs(rest.x))*smoothstep(.24,.57,UV.y);
		VERTEX.x+=sign(rest.x)*(lead_id==2?.004:.008)*curve;
		VERTEX.z+=(lead_id==2?.004:.007)*curve-.009*(1.-smoothstep(.1,.51,UV.y));
		if(lead_id==2){
			// The lower corners of the oral backing have to sit inside
			// the jaw, even when the chin turns away from the viewer.
			float base=(1.-smoothstep(.031,.044,rest.y))*smoothstep(.012,.03,abs(rest.x));
			VERTEX.x*=1.-.38*base;
			VERTEX.y+=.007*base;
			// Bring the lining behind the outer lip at oblique angles.
			VERTEX.z+=.009*curve*smoothstep(.034,.045,rest.y);
			VERTEX.z-=.005*base;
		}
	}
	if(lead_id>0){
		VERTEX.x*=1.-.093*collar;
		VERTEX.y-=.005*collar;
	}
	vec3 growth = vec3(0.13,-1.0,-0.46);
	growth = mix(growth, vec3(0.65,0.09,-1.0),smoothstep(0.14,0.215,rest.y));
	if(bangs) {
		float roll=smoothstep(.017,.08,rest.z);
		growth=mix(growth,vec3(pixie?-.58:-.32,-.98,.21),roll*(1.-smoothstep(.178,.219,rest.y)));
	}
	if(crop) growth=comb_axis(rest);
	if(part==9 || part==8 || part==3)growth=CUSTOM0.xyz;
	strand_axis = mat3(MODELVIEW_MATRIX)*growth;
	strand_light=vec4(.0);
	if((part==3 || part==8 || part==9) && (lead_id>0 || long_style)){
		vec3 transport=CUSTOM1.xyz;
		if(CUSTOM0.w<.0){
			// Locks on the shoulder turn with both the head and chest.
			float influence=1.-smoothstep(-.067,.099,rest.y);
			transport=mix(transport,mat3(shoulder_frame)*transport,influence);
			strand_axis=mat3(MODELVIEW_MATRIX)*mix(growth,mat3(shoulder_frame)*growth,influence);
		}
		strand_light=vec4(mat3(MODELVIEW_MATRIX)*transport,CUSTOM1.w);
	}
}

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
#include "res://scripts/street_reflection.gdshaderinc"
#endif
#include "res://scripts/portrait_skin.gdshaderinc"

// A signed distance along the haircut, measured on the undeformed head.
// Short hair is shaded directly on the skin before lifting into the crown.
float hairline(vec3 p){
	if(lead_id==1)return finger_hairline(p);
	if(crop){
		float peak=smoothstep(.006,.068,abs(p.x));
		float hair_loss=smoothstep(.041,.073,p.z)*(.012+.022*peak)*recession;
		return border(p)-hair_loss-.006*cut_lift*smoothstep(.052,.081,p.z);
	}
	if(fade_cut || curly) return fade_border(p);
	if(bangs && !pixie) {
		float edge=.152+.0026*sin(p.x*187.+.4)-.007*smoothstep(.046,.062,abs(p.x));
		return mix(fade_border(p),p.y-edge,smoothstep(.042,.077,p.z));
	}
	float z=p.z;
	float side=0.122-0.024*oval(p.zy,vec2(0.033,0.099),vec2(0.0105,0.024));
	float front=0.139+0.034*smoothstep(0.058,0.102,z)
		+0.0026*sin(135.0*p.x+0.8)-0.0020*cos(81.0*p.x)*smoothstep(0.062,0.107,z);
	float back=0.036+0.023*smoothstep(-0.079,-0.034,z);
	float edge=mix(back,side,smoothstep(-0.047,-0.011,z));
	edge=mix(edge,front,smoothstep(0.034,0.061,z));
	return p.y-edge;
}

// Two comb directions meet on top of the crown. Curved locks, individual
// shafts and highlight offsets share one filtered tile on every haircut.
vec4 comb(vec3 p){
	if(crop) return sweep_cut(p);
	if(bangs) return cut_strands(p);
	if(long_style && !tied) return loose_strands(p);
	float crown=smoothstep(.179,.226,p.y);
	float sweep=atan(p.x,p.z-.006+.000001);
	float turns=long_style ? .12 : .61*smoothstep(.068,.17,p.y);
	vec2 side=vec2(10.0*sweep/TAU+turns*sign(p.x)*smoothstep(.23,1.03,abs(sweep))-1.77*p.y-.73*smoothstep(.166,.23,p.y),p.y*11.0);
	vec2 top=vec2(p.x+.34*p.z+.004*sin(48.0*p.z),p.z);
	top.x+=.0028*sin(93.0*top.x+1.8);
	if(curly){
		// Fibres turn together in tight curls at the crown and temple.
		side*=1.6;
		top*=1.8;
		side.x+=.13*sin(p.y*557.+2.7*side.x)+.034*cos(47.*side.x+8.7*side.y);
		top.x+=.0052*sin(477.*p.z+68.*p.x);
	}
	vec4 wall=texture(fibers,side);
	return mix(wall,texture(fibers,top*vec2(15.5,9.0)),crown);
}

vec3 hair_tone(float strand){
	if(lead_id>0)return lead_hair_tone(rest,strand);
	// Lift deep shadows in dark hair. Keep warm highlights in bleached hair.
	vec3 pigment=dye.rgb;
	float lightness=clamp(dot(pigment,vec3(.65,.33,.02)),.0,1.0);
	vec3 brown=art_color(vec3(.125,.087,.062))*(1.0-lightness) + pigment*(.82-.18*lightness);
	float temple=smoothstep(.031,.078,abs(rest.x))*(1.-smoothstep(.149,.223,rest.y));
	// Keep the grey on individual shafts instead of evenly spaced
	// columns. Comb supplies the filtered strand value on the scalp.
	float fleck=part==0?smoothstep(.38,.81,strand):smoothstep(.11,.91,strand);
	// Dye does not reach the roots of the brow and beard. Preserve
	// highlights in pale cuts and a deeper, less saturated shadow.
	if(skin_depth>.5 || bangs || long_style){
		float root=1.-smoothstep(.139,.229,rest.y);
		float low=clamp((.51+root*.44)*(.41+.54*skin_depth),.0,1.);
		brown=mix(brown,art_color(vec3(.088,.068,.059)),low*.75);
	}
	float fade=clamp(silver*(.76+.37*temple),.0,1.);
	// The scalp is filtered at distance. The finer shafts pick up
	// silver individually and keep a dark underside at the roots.
	float streak=part==3 || part==0?fade*(.66+.38*fleck):
		mix(fade,smoothstep(1.-fade-.14,1.-fade+.14,fleck),.43)*smoothstep(.0,.11,silver);
	if(part==2 || part==4)streak*=part==4?.05:.35;
	vec3 pearl=art_color(mix(vec3(.372,.362,.357),vec3(.706,.69,.668),.36*fleck+.64*fade));
	return mix(brown,pearl,clamp(streak,.0,.96));
}

// Keep pigmentation and the small relief cues from the fitted studio
// atlas. Its broad light is divided out against the actor's cheek sample.
// The target swatch is shared with the body and the animated hands.
vec3 portrait_pigment(vec3 skin, vec2 f, float grain, float fine) {
	bool woman=lead_id==2;
	vec2 pixel=portrait_uv*vec2(1536.,1024.);
	vec2 eye=vec2(woman?1163.:399.,465.);
	vec2 span=vec2(abs(pixel.x-eye.x)-132.,pixel.y-eye.y);
	float lid_line=span.y-(woman?0.:3.)+.12*span.x;
	float lids=smoothstep(.95,1.25,length(vec2(span.x,lid_line)/(woman?vec2(69.,25.):vec2(68.,21.))));
	// Keep the eye surface out of the changing folds of the lid.
	float orbit=oval(f,vec2(iris_center,.113),vec2(.016,.006));
	lids*=1.-orbit*(.34+.66*closure);
	vec2 lip=pixel-(woman?vec2(1173.,749.):vec2(400.,721.));
	lip.y+=.00063*lip.x*lip.x;
	float speak=smoothstep(.001,.31,jaw_open);
	float lips=smoothstep(.54,1.12,length(lip/vec2(125.,woman?39.:27.)));
	lips=mix(.31+.69*lips,lips,speak);
	float edge=smoothstep(.033,.079,rest.z)*(1.-smoothstep(.052,.068,f.x));
	edge*=smoothstep(-.006,.014,f.y)*(1.-smoothstep(.157,.183,f.y));
	float brows=oval(f,vec2(iris_center,.129),vec2(.028,.006));
	float weight=edge*lids*lips*(1.-.58*brows);
	// The smile moves the dimple on the sculpt. Fade the fixed crease
	// on the front study where that fold is already modelled.
	float fold=oval(f,vec2(.031,.053),vec2(.013,.014));
	weight*=1.-(woman?.226:.288)*fold;
	vec2 uv=portrait_uv;
	// Registration around a rounded nose is slightly different along
	// the alar rim than it is on the flat cheek beside it.
	float tip=oval(f,vec2(.009,.070),vec2(.012,.009));
	uv.y+=(woman?.006:.004)*tip;
	// The alar crease casts its own shadow on the scan surface. Leave
	// these openings to geometry, especially through the tip of a grin.
	float ala=oval(f,vec2(.009,woman?.074:.070),vec2(.013,.009));
	weight*=1.-min(1.,1.71*ala)*(woman?.98:.36);
	vec3 detail=texture(player_skin,uv).rgb;
	vec3 envelope=textureLod(player_skin,uv,5.08).rgb;
	vec3 high=clamp((detail+.015)/(envelope+.015),vec3(.16),vec3(1.81));
	vec3 sample_tone=art_color(woman?vec3(.832,.551,.433):vec3(.814,.516,.417));
	vec3 field=clamp((envelope+.016)/(sample_tone+.016),vec3(.18),vec3(1.45));
	float local=dot(field,vec3(.26,.63,.11));
	vec3 tint=mix(vec3(local),field,.70);
	// Hold the creases at the outer eye and the warm half-tones of the
	// cheeks. The eyelid and lip masks keep moving edges on the rig.
	float contour=clamp((woman?.635:.769)-.13*brows-.32*orbit+.057*tip,.36,.84);
	vec3 base=performer_skin.rgb*(1.+contour*(tint-1.));
	float canthus=oval(f,vec2(.05,.108),vec2(.015,.012));
	// Hold contrast in brows and lip edges. Ease fixed creases from the
	// frontal study where live skin already deforms and casts shadows.
	float transfer=.982+.12*canthus-.26*orbit-.127*brows;
	if(woman){
		float under_eye=oval(f,vec2(.031,.099),vec2(.026,.010));
		transfer*=.963-.533*under_eye-.241*fold+.008*brows;
	}
	base*=1.+transfer*(high-1.);
	base*=1.+vec3(.055,-.012,-.034)*oval(f,vec2(.044,.082),vec2(.025,.029));
	return mix(skin,base*(1.+.051*grain+.027*fine),weight*.967);
}

void fragment() {
	glint=.5;
	filament=0.0;
	oil=1.;
	vec3 n=normalize(NORMAL);
	float wet=reaction.z;
	vec2 f=vec2(abs(rest.x),rest.y);
	float shadow=1.0-(cap?0.37:0.105)*smoothstep(0.095,0.169,rest.y);
	vec3 color=vec3(0.0);
	vec3 bounce=vec3(0.0);
	float rough=0.52;
	float shine=0.23;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	float footprint=max(length(dx),length(dy));
	float close=1.0-smoothstep(.0008,.0033,footprint);
	if(part==0) {
		float rose=0.;
		vec3 base = texture(skin_map,UV).rgb;
		vec3 variation=lead_id==1?base:texture(complexion_detail,UV).rgb;
		// Use the secondary complexion on the forehead and cheeks only.
		// The actor's own atlas always supplies the eyes and lips.
		float midface = smoothstep(0.056,0.090,rest.z);
		float plain_orbit = smoothstep(0.018,0.032,length((f-vec2(0.031,0.114))*vec2(0.84,1.0)));
		float along_nose = smoothstep(0.049,0.077,f.y);
		base=mix(base,variation,0.59*relief_gain*plain_orbit*along_nose*midface);
		// Fit cheek, brow, nose and lip pigment in bind space. The
		// eyelids, eyeballs, teeth and moving jaw are still separate geometry.
		if(lead_id==1){
			// Independent landmark field. Input is the unposed location so
			// the freckles and folds stay attached during a grin or a blink.
			vec2 at=vec2(rest.x+.072,.206-rest.y)/vec2(.144,.216);
			vec3 pigment=texture(duo,at).rgb;
			float edge=smoothstep(.036,.089,rest.z)*(1.-smoothstep(.049,.071,f.x));
			edge*=smoothstep(-.009,.017,f.y)*(1.-smoothstep(.166,.198,f.y));
			float lids=oval(f,vec2(.0312,.112),vec2(.018,.006));
			base=mix(base,pigment,.34*edge*(1.-.72*lids));
		}
		vec2 detail_normal = texture(skin_normal,UV).rg*2.0-1.0;
		float sheen = texture(skin_specular,UV).r;
		float throat=(1.-smoothstep(-.018,.057,rest.y))*(1.-smoothstep(.026,.068,rest.z));
		vec2 collar = vec2(atan(rest.x,rest.z+.024)*.052,rest.y);
		// Match the diffuse colour to the exposed arms before adding beard,
		// grain and baked shadows. The old scan turns pale *above* the
		// neck island, especially at the jaw hinge and behind the ear.
		float side_wall=1.-smoothstep(.004,.078,rest.z);
		float contour=1.-smoothstep(.022,.126,rest.y);
		float pinna_keep=smoothstep(.062,.073,f.x)*smoothstep(.043,.068,f.y);
		float mantle=max(throat,side_wall*contour*(1.-.84*pinna_keep));
		mantle=max(mantle,smoothstep(.039,.061,f.x)*(1.-smoothstep(.039,.096,f.y))*(1.-pinna_keep));
		vec3 body=lead_id>0?performer_skin.rgb:resident_tone.rgb;
		if(lead_id==0 && resident_tone.a<.5)body=textureLod(skin_map,vec2(.759,.435),5.).rgb;
		base*=1.0+vec3(.28,.245,.19)*skin_depth;
		if(mantle>.001){
			// Retain the high frequencies of the scan above the UV split.
			// Use continuous grain coordinates around both sides of the cut.
			vec3 field=textureLod(skin_map,UV,4.3).rgb*(1.+vec3(.28,.245,.19)*skin_depth);
			vec3 detail=clamp((base+.018)/(field+.018),vec3(.69),vec3(1.31));
			float sample_mix=(1.-smoothstep(.29,.94,throat))*(.21+.57*close);
			vec3 tone=body/max(skin_gain,vec3(.05));
			base=mix(base,tone*(1.+sample_mix*(detail-1.)),mantle*(lead_id==1?.986:.92));
		}
		float face = smoothstep(0.035,0.086,rest.z);
		float mouth=lead_id==2?.048:mouth_height;
		float lip = oval(f,vec2(0.0,mouth),vec2(0.0225,0.0085))*face;
		float nose = oval(f,vec2(0.0,0.078),vec2(0.017,0.026))*face;
		// Keep the highlight on the soft lower lip. A strong white
		// reflection on the narrow fold above the mouth reads as a scar.
		float above=oval(f,vec2(.0,mouth+.013),vec2(.016,.006))*face;
		oil=(1.-.897*above)*(1.-.77*throat);
		float cheek = oval(f,vec2(0.041,0.079),vec2(0.026,0.020))*face;
		float socket = oval(f,vec2(0.031,0.114),vec2(0.022,0.014))*face;
		float temple = oval(f,vec2(0.056,0.108),vec2(0.014,0.012))*face;
		float forehead = oval(f,vec2(0.003,0.153),vec2(0.041,0.026))*face;
		float ear = smoothstep(0.069,0.085,f.x)*(1.0-face);
		float blush = (.37+.32*effort.x+.22*effort.w)*cheek+.29*nose+.73*ear+.25*socket;
		vec2 tex = UV*vec2(4.55,10.9)+vec2(phase,0.439*phase);
		vec4 grain = texture(epidermis,tex);
		vec4 mottling = texture(epidermis,tex*0.292+vec2(0.62,0.04));
		// One small field serves three scales. Rotate the finest layer
		// and its slopes together to hide repeated motifs on a cheek.
		float fine_weight=1.-smoothstep(.00024,.00114,footprint);
		vec2 micro_uv=vec2(.8*tex.x-.6*tex.y,.6*tex.x+.8*tex.y)*3.2;
		vec4 micro=texture(epidermis,micro_uv+vec2(.377,.126));
		vec2 grad=micro.rg-.5;
		float dust=(micro.b-.5)*fine_weight;
		grain=mix(grain,texture(epidermis,collar*10.3),throat);
		mottling=mix(mottling,texture(epidermis,collar*3.0),throat);
		float pore = (grain.b-0.5)*.9+.098*dust;
		float soft_noise = mottling.b-0.5;
		float fleck = freckles*max(grain.a,0.55*mottling.a)*max(cheek+0.83*nose,0.29);
		vec2 slope = (grain.rg-0.5)*2.0;
		float strength = (0.171+0.076*cheek+0.046*nose+0.058*age)*(1.0-0.39*socket);
		slope = strength*slope+(mottling.rg-0.5)*0.068;
		slope+=vec2(.8*grad.x+.6*grad.y,.8*grad.y-.6*grad.x)*fine_weight*.231;
		oil*=clamp(1.-.24*pore+.15*soft_noise+.13*dust,.74,1.21);
		slope += detail_normal*vec2(1.0,-1.0)*relief_gain*(1.0-throat)*(.13+.87*midface);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		slope*=1.32;
#endif
		if(lead_id>0)slope*=lead_id==1?.88-.07*forehead:.822;
		else if(resident_tone.a>.5){
			float chin=face*(1.-smoothstep(.026,.049,f.y));
			slope*=(.799+.114*age)*(1.-.57*chin-.12*cheek);
		}
		// A thin, interrupted crease under the eyes and short radiating lines
		// follow the cheek. Forehead ridges increase with a startled reaction.
		float lid_y = f.y-0.103-5.7*pow(abs(f.x-0.031),2.0);
		float arc = lid_y*687.0+0.15*mottling.b;
		float crease = exp(-arc*arc)*oval(f,vec2(0.032,0.103),vec2(0.019,0.013))*face;
		float fan = atan(f.y-0.11,max(0.001,f.x-0.048));
		float eye_rays = pow(max(0.0,cos(16.0*fan + 1.81*mottling.b + 0.042*sin(154.0*rest.x))),7.0)*temple*smoothstep(.047,.056,f.x);
		float furrows = f.y*1013.0 + f.x*f.x*1710.0 + 1.13*sin(rest.x*90.0+5.0*phase) + mottling.b;
		float folds = forehead*pow(max(0.0,cos(furrows)),5.0)*(0.22+0.54*reaction.x+age);
		if(lead_id==2){crease*=.19; folds*=.34;}
		float wrinkling = close*(crease*.133+eye_rays*age*.102+.038*folds);
		if(lead_id==1){
			float trace=.5+.5*cos(84.*rest.x+8.*rest.y);
			folds*=.4+.47*trace;
			wrinkling=(.35+.65*close)*(.225*crease+.138*eye_rays+.059*folds);
		}
		// The philtrum splits above the cupid's bow. Work in the scan's
		// rest coordinates so lip relief moves with speech and smiles.
		float bow=(lead_id==0?mouth+.007:(lead_id==2?.056:.0461))+.0017*exp(-pow(abs(f.x-.005)*318.,2.))-.218*max(.0,f.x-.005);
		float width=1.-smoothstep(.014,.025,f.x);
		float phil=oval(f,vec2(.0,mouth+.012),vec2(.0036,.006))*face;
		float ridge=oval(f,vec2(.005-.14*(f.y-mouth-.006),mouth+.011),vec2(.0016,.0055))*face;
		float border=oval(f,vec2(f.x,bow),vec2(.01,.00094))*face*width;
		float lower=oval(f,vec2(.0,lead_id==2?.043:mouth-.0032),vec2(.015,.0034))*face;
		float lip_phase=rest.x*(3430.-25400.*(f.y-.042))+1.35*soft_noise+.71*sin(rest.x*1193.);
		// Break up the regular ridges on the close-up lip surface.
		if(lead_id==2)lip_phase+=1.9*sin(1327.*rest.x+91.*rest.y)+mottling.b;
		float channels=sin(lip_phase)*(lead_id==0?.46:.21)*close*lip*(1.-smoothstep(.00026,.00076,footprint));
		#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		// Use the undeformed lip loops. The centre remains smoother and
		// catches light on the lower lip even as it rounds during speech.
		vec2 track=vec2(rest.x*(47.-381.*(f.y-mouth)),(f.y-mouth)*59.+.18*soft_noise);
		vec3 detail=texture(lip_map,track).rgb-vec3(.382,.381,.502);
		channels=channels*.36+lip*close*(.39*detail.r+.19*detail.b);
		oil*=1.+lip*close*(.41*detail.g-.17*detail.r);
#endif
		float cupid=(.062*ridge-.086*phil+.077*border+.057*lower)*close*(lead_id==0?.38:1.);
		slope.x+=.054*channels+.048*ridge;
		slope.y-=.071*border;
		slope.x += 0.097*arc*crease + 0.051*sin(furrows)*folds;
		vec2 du=dFdx(tex),dv=dFdy(tex);
		vec3 u=cross(dy,n),v=cross(n,dx);
		vec3 tangent=u*du.x+v*dv.x, bitangent=u*du.y+v*dv.y;
		n=normalize(n+close*(tangent*slope.x+bitangent*slope.y)*inversesqrt(max(1e-18,max(dot(tangent,tangent),dot(bitangent,bitangent)))));
		float growth = 1.0-smoothstep(.009,.043,rest.y-10.1*f.x*f.x+.009*mottling.b);
		growth *= smoothstep(.009,.060,rest.z)*(1.0-smoothstep(.042,.097,f.y));
		float mustache = oval(f,vec2(.0125,mouth+.0125-.13*f.x),vec2(.014,.0068))*face;
		float tuft = oval(f,vec2(.002,.029),vec2(.008,.005))*face;
		if(lead_id==1){
			// The same short stubble continues over the upper lip. Use
			// discrete follicle detail instead of a band of beard pigment.
			mustache*=.66;
			tuft*=.44;
		}
		growth = max(growth,tuft*.91);
		growth *= smoothstep(-.018,.002,rest.y);
		growth *= 1.-.53*oval(f,vec2(.018,.027),vec2(.01,.008))*face;
		float beard=stubble*max(growth,mustache)*(1.0-smoothstep(0.17,0.48,lip));
		vec3 skin=base*skin_gain*(lead_id==1?vec3(1.005,1.041,1.064):vec3(1.003,0.985,0.971));
		skin *= mix(vec3(1.0),vec3(1.035,0.907,0.885),blush*(lead_id>0?.39:1.));
		skin *= mix(vec3(1.0),vec3(1.004,0.89,0.918),lip);
		
		if(stubble>.0){
			// One continuous strip wraps the chin and follows the jaw.
			// The filtered contact shadow survives after subpixel tips retire.
			float sweep=atan(rest.x,rest.z+.012)*.094;
			vec2 comb_uv=vec2(sweep,-rest.y+.11*abs(rest.x));
			comb_uv.x-=.0021*sin(rest.y*137.+sweep*61.);
			vec3 hair=texture(whiskers,comb_uv/.052+phase).rgb;
			float pigment=clamp(.49+.61*hair.g+1.06*hair.r-.14*hair.b-.18*pore,.0,1.71);
			skin=mix(skin,skin*vec3(.22,.31,.43),min(1.,beard*pigment));
		}
		skin *= 1.0+(.131+beard*.19)*pore+.069*soft_noise-wrinkling+cupid+.036*channels;
		// Blood close to the surface varies across the cheek and ear.
		float flush=(lead_id==1?.23:.65)*(.46*cheek+.34*ear+.25*nose)*(.66+mottling.b+.26*sin(phase*TAU));
		skin*=1.+vec3(.065,-.034,-.043)*flush;
		skin*=1.-(lead_id==1?.031:.092)*oval(f,vec2(.0,.031),vec2(.014,.003))*face;
		skin *= 1.0+vec3(0.033,-0.006,-0.018)*soft_noise;
		skin *= 1.0-vec3(0.45,0.65,0.76)*fleck;
		// The alar fold and lip corners stay with the expression. They
		// soften in the distance and strengthen when the cheek lifts.
		float laugh_line=f.x-.015-(.065-f.y)*(.34+.12*expression)-.0014*soft_noise;
		float furrow=1.-smoothstep(.0001,.0034,abs(laugh_line));
		furrow*=smoothstep(.033,.052,f.y)*(1.-smoothstep(.06,.074,f.y))*face;
		float mouth_edge=oval(f,vec2(.0218,mouth),vec2(.004,.0026))*face;
		skin*=1.-furrow*(.041+.12*age+.047*expression)*close-.16*mouth_edge;
		float ao = mix(0.19,1.0,cavity)*(1.0-0.083*socket)*shadow;
		ao *= .675+.325*smoothstep(-.082,-.013,rest.y);
		// Neck muscles and the hollow under the jaw are now part of
		// the surface. Their light transport moves with the jaw.
		ao *= 1.0-(lead_id>0?.061:.11)*throat*smoothstep(-.007,.031,rest.z);
		if(lead_id>0){
			skin*=1.-.029*throat;
			float ear=smoothstep(.072,.083,abs(rest.x));
			skin*=1.-.104*ear;
			if(lead_id==1){
				// Contact beneath the mandible fades towards the collar.
				float under_jaw=smoothstep(-.048,.002,rest.y)*smoothstep(-.046,.014,rest.z);
				ao*=1.-.154*under_jaw*throat;
				skin*=1.+vec3(.056,.039,.027)*throat;
				float brow_sheen=face*smoothstep(.141,.187,f.y)*(1.-smoothstep(.049,.071,f.x));
				skin=mix(skin,art_color(vec3(.849,.652,.525))*(1.+.127*pore+.076*soft_noise),.056*brow_sheen);
				float around=face*smoothstep(.082,.099,rest.z)*(1.-smoothstep(.024,.04,f.x))*(1.-smoothstep(.008,.023,abs(f.y-.043)));
				float rim=UV.x;
				float side_roll=smoothstep(.004,.026,f.x);
				float seam=smoothstep(.735+.009*side_roll,.741+.007*side_roll,rim)*(1.-smoothstep(.766-.005*side_roll,.774-.005*side_roll,rim));
				seam*=1.-smoothstep(.017,.026,f.x);
				float upper=smoothstep(.721+.004*side_roll,.732+.005*side_roll,rim);
				float lower_tint=1.-smoothstep(.784-.009*side_roll,.792-.008*side_roll,rim);
				float taper=1.-smoothstep(.022,.032,f.x);
				float tint=upper*lower_tint*taper;
				vec3 pale=art_color(vec3(.838,.613,.5));
				vec3 lip_tone=art_color(mix(vec3(.702,.347,.296),vec3(.647,.311,.285),1.-smoothstep(.732,.767,rim)));
				vec3 lip_skin=mix(pale,lip_tone,tint)*(1.-.255*seam+.159*pore+.051*soft_noise+.034*channels);
				skin=mix(skin,lip_skin,(.112+.743*tint)*around);
				skin*=1.-vec3(.04,.11,.092)*around*tint;
				ao=mix(ao,.955-.237*seam,.853*around);
				n=normalize(mix(n,normalize(NORMAL),.093+.46*around));
				float dimples=oval(f,vec2(.026,.048),vec2(.0065,.0054))*face;
				skin*=1.-vec3(.071,.102,.107)*dimples;
				float blend=oval(f,vec2(.028,.05),vec2(.009,.006))*face;
				skin=mix(skin,art_color(vec3(.746,.494,.414))*(1.+.116*pore),.25*blend);
				ao*=1.-.077*blend;
				float philtrum=oval(f,vec2(.0048,.0545),vec2(.0019,.006))*face;
				skin*=1.+.061*philtrum;
				float alar=oval(f,vec2(.0109,.0693+.304*(f.x-.0112)),vec2(.0044,.00245))*face;
				float under=oval(f,vec2(.0082,.0642),vec2(.0121,.0046))*face;
				float soft_fold=oval(f,vec2(.031,.103+6.6*pow(abs(f.x-.031),2.)),vec2(.0161,.00161))*face;
				float lid_edge=oval(f,vec2(.034,.12-4.72*pow(abs(f.x-.034),2.)),vec2(.0131,.0012))*face;
				float jawline=oval(f,vec2(.023,.014+.206*f.x),vec2(.049,.017))*face;
				// Break the cooler beard shadow with reflected light from the neck.
				vec3 lower_cheek=art_color(vec3(.824,.592,.46))*(1.+.138*pore+.076*soft_noise);
				skin=mix(skin,lower_cheek,.198*jawline*(1.-tint*around));
				ao*=1.-(.29*alar+.06*under+.12*soft_fold+.218*lid_edge)*close;
				float nose_pad=oval(f,vec2(.0,.071),vec2(.0096,.0068))*face;
				float chin_hollow=oval(f,vec2(.003,.0238),vec2(.015,.0033))*face;
				float crease_mouth=oval(f,vec2(.019,.046),vec2(.0046,.006))*face;
				skin*=1.+.078*nose_pad-.026*chin_hollow-.041*crease_mouth;
				float short_hair=oval(f,vec2(.008,.055),vec2(.018,.0057))*face;
				vec3 natural=art_color(vec3(.819,.602,.491))*(1.+.147*pore+.051*soft_noise);
				skin=mix(skin,natural,short_hair*.23*(1.-tint));
				float orb=oval(f,vec2(.018,.128),vec2(.006,.013))*face;
				skin*=1.-vec3(.018,.017,.012)*orb;
				float pad=oval(f,vec2(.039,.076),vec2(.024,.02))*face;
				float line=.018+.58*(.072-f.y);
				float fold=oval(f,vec2(line,.063),vec2(.0048,.012))*face;
				skin*=1.+vec3(.014,-.011,-.018)*pad-.109*fold;
				float hollow=oval(f,vec2(.027,.106),vec2(.018,.007))*face;
				skin*=1.-vec3(.052,.063,.055)*hollow;
				skin*=1.+vec3(.014,-.029,-.012)*pad;
				n=normalize(mix(n,normalize(NORMAL),.19));
			}
		}
		if(lead_id==2){
			// This face has a higher mouth than the rest of the cast.
			// Follow its actual UV loops as they roll into the mouth, so
			// colour stays on the vermilion through speech and jaw motion.
			float perioral=face*(1.-smoothstep(.022,.035,f.x))*smoothstep(.028,.039,f.y)*(1.-smoothstep(.057,.067,f.y));
			float rim_u=UV.x;
			float crest=.7238-.0041*exp(-pow(abs(f.x-.006)*221.,2.))+.012*smoothstep(.01,.024,f.x);
			float lower_edge=.789-.012*smoothstep(.011,.024,f.x);
			float contour=smoothstep(crest-.0051,crest+.0051,rim_u)*(1.-smoothstep(lower_edge-.0048,lower_edge+.0048,rim_u));
			float opening=smoothstep(.736,.752,rim_u)*(1.-smoothstep(.764,.778,rim_u));
			float upper=1.-smoothstep(.751,.765,rim_u);
			float tint=contour*(1.-smoothstep(.015,.0249,f.x));
			// Limit the accent to the front loops, leaving gums in shadow.
			perioral*=smoothstep(.080,.093,rest.z);
			vec3 cheek_tone=textureLod(duo,vec2(.821+.46*rest.x,.585+f.y*.43),2.).rgb;
			cheek_tone*=vec3(.92,.958,.97)*(1.+.093*pore+.039*soft_noise);
			vec3 lipstick=mix(art_color(vec3(.749,.344,.362)),art_color(vec3(.713,.319,.339)),upper);
			rose=tint*perioral;
			float gloss=oval(f,vec2(.007,.044),vec2(.012,.0029));
			lipstick*=1.+.114*pore+.128*channels-.119*opening-.073*smoothstep(.013,.022,f.x);
			lipstick+=art_color(vec3(.24,.159,.164))*.36*gloss*(1.+1.51*channels);
			float complexion=face*(1.-.55*socket)*(1.-smoothstep(.155,.196,f.y));
			vec3 warmth=art_color(vec3(.88,.69,.592))*(1.+.09*pore+.043*soft_noise);
			skin=mix(skin,warmth,complexion*(.103+.042*forehead));
			float upper_orbit=oval(f,vec2(.029,.123),vec2(.024,.014))*face;
			skin=mix(skin,warmth,.19*upper_orbit);
			ao=mix(ao,.956,.48*upper_orbit);
			float bloom=oval(f,vec2(.046,.081+.24*(f.x-.044)),vec2(.021,.014))*face;
			float light=oval(f,vec2(.042,.092),vec2(.017,.007))*face;
			skin*=1.+vec3(.026,-.019,-.006)*bloom+.039*light;
			oil*=1.+.28*light+.36*gloss*tint;
			skin=mix(skin,mix(cheek_tone,lipstick,tint),perioral*(.083+.846*tint));
			skin*=1.-.74*(1.-smoothstep(.082,.094,rest.z))*smoothstep(.02,.4,jaw_open)*face*(1.-smoothstep(.014,.022,f.x))*(1.-smoothstep(.012,.02,abs(f.y-.048)));
			ao=mix(ao,.965-.138*opening,perioral*.93);
			skin*=vec3(1.006,1.04,1.056);
			skin=mix(skin,skin*vec3(.937,.874,.837),smoothstep(.044,.059,f.x)*face*(1.-smoothstep(.036,.075,f.y)));
			n=normalize(mix(n,normalize(NORMAL),.164+.18*perioral));
		}
		if(lead_id==0 && resident_tone.a>.5){
			resident_skin(f,UV,face,lip,cheek,pore,soft_noise,channels,beard,skin,ao);
		}
		if(beard_shape>0){
			float region=beard_region(rest);
			float arc=atan(rest.x,rest.z+.009)*1.77;
			vec4 shafts=texture(fibers,vec2(arc+.048*sin(rest.y*128.+3.*arc),rest.y*15.6));
			float fleck=clamp(.32*grain.r+.71*shafts.b+.14*soft_noise,.0,1.);
			float stipple=.55*shafts.r+.32*mottling.b+.35*grain.b;
			float ink=smoothstep(.0,.9,region+.39*(stipple-.62));
			ink*=smoothstep(.0,.5,region);
			vec3 shade=beard_ink(hair_tone(UV2.y),fleck)*(.27+stipple*1.19);
			skin=mix(skin,shade,ink*((lead_id==1?.139:.303)+min(.407,beard_length*36.)));
			n=normalize(n+vec3((shafts.g-.5)*.38,(shafts.b-.5)*.23,0.)*ink);
			oil*=1.-ink*.59;
		}
		vec3 capillaries=skin_field(rest,phase);
		skin*=skin_tint(capillaries,.77*(1.-.72*lip));
		n=apply_skin_relief(VERTEX,n,capillaries.b*.51);
		// Warm pigment around the cheek and ear, cooler along the jaw.
		// Preserve the atlas highlights after matching the player's tone.
		float tissue=(.36+cheek*.57+.28*ear+.21*nose)*(1.-.64*lip);
		vec3 vascular=vec3(.039,-.028,-.057)*soft_noise*tissue;
		skin*=1.+vascular+(.016*pore+.011*dust)*close;
		if(lead_id>0) {
			skin*=1.+vec3(-.021,.013,.029)*cheek;
			float fold_x=(lead_id==1?.032:.029)-.47*(f.y-.049)-7.*(f.y-.049)*(f.y-.049);
			float line=oval(f,vec2(fold_x,.056),vec2(.0022,.015));
			float cheek_edge=oval(f,vec2(fold_x+.004,.056),vec2(.004,.016));
			float grin=face*smoothstep(.04,.67,expression)*(1.-speech.y);
			skin*=1.+(.038*cheek_edge-.089*line)*grin;
			float jaw=smoothstep(.04,.071,f.x)*(1.-smoothstep(.044,.092,f.y));
			skin*=1.-vec3(.088,.051,.021)*jaw;
		}
		if(lead_id>0){
			skin=portrait_pigment(skin,f,pore,soft_noise);
			if(lead_id==2){
				// Blend uneven low-frequency pigment into her own skin tone.
				// Keep pores in the normals and leave expression edges clear.
				float features_mask=max(oval(f,vec2(.0,.047),vec2(.026,.012)),
					oval(f,vec2(.030,.115),vec2(.019,.008)));
				float plain=face*(1.-smoothstep(.139,.171,f.y))*(1.-smoothstep(.051,.068,f.x));
				plain*=1.-smoothstep(.14,.81,features_mask);
				plain*=1.-.83*oval(f,vec2(.005,.073),vec2(.013,.008));
				float trough=oval(f,vec2(.029,.098),vec2(.024,.009))*face;
				float chin=oval(f,vec2(.013,.024),vec2(.036,.015))*face;
				vec3 even=performer_skin.rgb*vec3(1.073,1.01,.986)*(1.+.055*pore+.026*soft_noise);
				skin=mix(skin,even,plain*(.086+.19*trough+.098*chin));
				skin*=1.+vec3(.083,.117,.111)*trough+.051*chin;
				ao=mix(ao,.962,.271*trough);
			}
			// Carry the cheek warmth into the fold as the muscle lifts.
			float smile_pad=oval(f,vec2(.031,.053),vec2(.014,.014))*face;
			float smile_turn=oval(f,vec2(.030-.54*(f.y-.051),.055),vec2(.003,.013))*face;
			float sun=oval(f,vec2(.044,.080),vec2(.025,.021))*face;
			skin*=1.+sun*vec3(.051,-.031,-.039);
			if(lead_id==2){
				vec3 tissue_tone=performer_skin.rgb*vec3(1.,.79,.708)*(1.+.086*pore+.052*soft_noise);
				skin=mix(skin,tissue_tone,.265*smile_pad*(1.-lip));
				skin*=1.-vec3(.021,.068,.091)*smile_pad;
				// Follow the actual lip border even when a vowel changes
				// its silhouette. Keep the inner mouth and teeth untouched.
				skin*=1.+vec3(.013,-.122,-.071)*rose;
				float high_cheek=oval(f,vec2(.047,.077+.31*(f.x-.047)),vec2(.018,.013))*face;
				skin*=1.+vec3(.035,-.021,-.017)*high_cheek;
				oil*=1.+.46*rose;
			}
			skin*=1.-(lead_id==2?.038+.153*expression:.074+.147*expression)*smile_turn;
			// The sides of the nose turn away from the soft cheek shadow.
			// Keep the line narrow and let it deepen as the cheek moves up.
			float alar=oval(f,vec2((lead_id==2?.013:.015)+.31*(.068-f.y),.069),vec2(.0028,.0055));
			float septum=oval(f,vec2(.002,.066),vec2(.0041,.0038));
			float joy=smoothstep(.08,.71,expression)*(1.-speech.y);
			float edge=oval(f,vec2(.024-.49*(f.y-.054),.054),vec2(.0021,.012));
			float pad=oval(f,vec2(.031-.43*(f.y-.058),.058),vec2(.0053,.013));
			skin*=1.+face*((lead_id==2?.159:.052)*septum-.064*alar+joy*(.019*pad-.026*edge));
			// Shade the nostril floor under the alar rim. The curved contact
			// follows the actual tip of each nose when the upper lip moves.
			float nostril_y=(lead_id==2?.0728:.0684)-31.*pow(abs(f.x-.009),2.);
			float opening=oval(f,vec2(lead_id==2?.0081:.0097,nostril_y),vec2(lead_id==2?.0036:.0043,.00216))*face;
			if(lead_id==2){
				// A soft warm return beneath the nose keeps the cavity in
				// shadow and the two rims distinct in diffuse skylight.
				float recess=1.-smoothstep(.104,.108,rest.z);
				float inner=oval(f,vec2(.0074,nostril_y),vec2(.0039,.00146))*face;
				float floor_mask=smoothstep(.05,.69,inner)*recess;
				float wing=oval(f,vec2(.0101,.074),vec2(.0094,.009))*face;
				float bulb=oval(f,vec2(.0,.076),vec2(.0094,.008))*face;
				vec3 flesh=performer_skin.rgb*vec3(1.03,.88,.848)*(1.+.1*pore+.095*soft_noise);
				// Avoid double-darkening the shadow from the original scan.
				skin=mix(skin,flesh,.62*max(wing,bulb));
				skin*=1.+.091*bulb-.068*wing;
				skin=mix(skin,performer_skin.rgb*vec3(.237,.111,.088),.43*floor_mask);
				oil*=1.-max(floor_mask,inner);
				skin*=1.-.077*opening;
				// The upper lip sits in the diffuse shadow of the nose.
				float underside=oval(f,vec2(.007,.064),vec2(.012,.0059))*face;
				skin*=1.-vec3(.038,.058,.072)*underside;
				// Remove the fixed shadow in the source pigment between
				// the nostrils. The actual septum still occludes the key.
				float column=oval(f,vec2(.0,.065),vec2(.0049,.0062))*face;
				skin=mix(skin,flesh,.78*column);
				ao=mix(ao,.94,.69*column);
				// The portrait study is evenly lit below the nose. Restore
				// the paired ridges on the moving lip and a shallow groove.
				float local=face*close*(1.-rose);
				skin*=1.+local*(.05*ridge-.075*phil+.044*border);
			}else{
				// Round the tip and preserve the separation between the
				// two nostrils under the rim in side light.
				float tip=oval(f,vec2(.001,.074),vec2(.010,.008))*face;
				float ridge=oval(f,vec2(.009,.0696+.18*(f.x-.009)),vec2(.0042,.00233))*face;
				float columella=oval(f,vec2(.001,.066),vec2(.005,.005))*face;
				skin=mix(skin,performer_skin.rgb*vec3(.89,.67,.604)*(1.+.083*pore),.81*columella);
				skin*=1.+vec3(.168,.006,-.023)*tip-.61*ridge-.067*opening;
				oil*=1.+.38*tip-.55*ridge;
			}
		}
		// Recover fine colour variation after matching the frontal
		// study to the arm. These fields move with the expression.
		if(lead_id==2){
			float clear=face*(1.-rose)*(1.-socket)*close;
			float tissue_mask=clear*(.48+.41*cheek+.36*nose+.26*forehead);
			float mottled=.183*pore+.096*soft_noise+.121*dust;
			vec3 capillary=vec3(.123,-.074,-.131)*capillaries.r;
			vec3 melanin=vec3(.312,.412,.472)*max(.0,capillaries.g);
			skin*=1.+tissue_mask*(mottled+capillary-melanin);
			skin*=1.-vec3(.349,.471,.524)*fleck*clear;
		}
		// Gentle falloff along each brow. Colour is carried by the skin
		// between individual strands, even when they are smaller than a pixel.
		float brow_arc=.127+.0038*exp(-pow(abs(f.x-.038)*92.,2.));
		float arch_tone=oval(f,vec2(.031,brow_arc),vec2(.021,.0037))*face;
		skin*=1.-arch_tone*(lead_id==1?.168:(lead_id==2?.217:.18));
		color=skin*ao;
		float mouth_inside=face*step(.85,UV.y)*(1.0-smoothstep(.019,.031,f.x))*(1.0-smoothstep(.026,.038,abs(rest.y-.035)));
		color=mix(color,art_color(vec3(.139,.036,.045))+.084*color,
			.98*smoothstep(.02,.32,jaw_open)*mouth_inside);
		float brow_y=(lead_id==1?.125:.1245)+(lead_id==1?.0025:.0026)*exp(-pow(abs(f.x-.039)*69.0,2.0));
		float brow_root=oval(f,vec2(.031,brow_y),vec2(.022,.0047))*face;
		color*=1.0-(lead_id==1?.64:(lead_id==0?.63:.761))*((lead_id>0?.39:.23)+.274*smoothstep(.0006,.0017,footprint))*brow_root;
		if(lead_id==0 && resident_tone.a>.5){
			float lift=.0012*nuance.y*smoothstep(.025,.048,f.x);
			float line=.128+lift+.0026*exp(-pow(abs(f.x-.039)*88.,2.));
			float bed=oval(f,vec2(.032,line),vec2(.021,.0031))*face;
			color*=1.-(.25+.32*brow_density-.11*silver)*bed;
		}
		float upper_lid=oval(f,vec2(.032,.117-12.*pow(abs(f.x-.032),2.)),vec2(.014,.0014))*face;
		if(lead_id==2) {
			// Feather the lash line into a very short wing at the outer corner.
			// Fit to the root ribbon on the sculpt, whose apex is at
			// 119.5 mm. The base skin and lash roots blink together.
			float arch=.1189-26.5*pow(abs(f.x-.0315),2.);
			float wing=smoothstep(.039,.048,f.x);
			float line=mix(arch,.1167+.40*(f.x-.042),wing);
			float liner=oval(f,vec2(.034,line),vec2(.017,.00191))*face;
			liner*=smoothstep(.016,.024,f.x)*(1.-smoothstep(.042,.049,f.x));
			float shadow_lid=oval(f,vec2(.039,arch+.0035),vec2(.016,.0038))*face;
			float fold=oval(f,vec2(.031,arch+.0035),vec2(.015,.00076))*face;
			color*=1.+(.123*shadow_lid-.262*fold)*(1.-closure);
			color=mix(color,art_color(vec3(.61,.425,.36)),.29*shadow_lid);
			color=mix(color,art_color(vec3(.103,.061,.057)),.863*liner);
			float brow=.127+.0031*exp(-pow(abs(f.x-.036)*80.,2.));
			float hair_shadow=oval(f,vec2(.032,brow),vec2(.018,.0036))*face;
			// The tail narrows toward the temple while the hairs at the
			// inner edge feather into the bridge in the close view.
			float tail=smoothstep(.034,.052,f.x);
			float shape=.1333-.0045*tail-.0039*pow(abs(f.x-.035)/.020,2.);
			float brow_fill=oval(f,vec2(.032,shape),vec2(.020,.0036-.00161*tail));
			brow_fill*=face*smoothstep(.011,.021,f.x)*(1.-smoothstep(.046,.055,f.x));
			color*=1.-.086*hair_shadow-.49*brow_fill;
		}
		if(lead_id==1){
			// The movable lid crease and the cast shadow beneath the brow
			// are distinct from the line of lashes.
			float glabella=oval(f,vec2(.006+.17*(f.y-.142),.139),vec2(.0024,.009));
			float cheek_fold=oval(f,vec2(.052,.104+.002*sin(222.*f.x)),vec2(.008,.001));
			color*=1.-face*(.083*glabella+.087*cheek_fold);
			float arc_y=.1203-15.1*(f.x-.031)*(f.x-.031)+.0007*smoothstep(.017,.048,f.x);
			float crease_lid=oval(f,vec2(.031,arc_y),vec2(.015,.00116))*face;
			color*=1.+.098*upper_lid-.207*crease_lid*(1.-closure);
			float shadow_lid=oval(f,vec2(.031,.1162-17.*pow(abs(f.x-.031),2.)),vec2(.013,.00135))*face;
			color*=1.-.295*shadow_lid*(1.-closure);
			color*=1.-.083*oval(f,vec2(.031,.108),vec2(.02,.003))*face;
		}
		color*=1.-.152*upper_lid*(1.-closure);
		// Soft pink inner corner and a narrow wet line above the lower lid.
		float corner=oval(f,vec2(.019,.1098),vec2(.0035,.0028))*face;
		float rim_y=(lead_id>0?.1064:.1075)+6.3*pow(abs(f.x-.032),2.);
		float lid=oval(f,vec2(.032,rim_y),vec2(.012,.0011))*face;
		color*=1.+vec3(.087,-.09,-.074)*(corner+.45*lid);
		color+=art_color(vec3(.13,.089,.079))*lid*close*(1.-closure);
		if(lead_id==0){
			float arch=oval(f,vec2(iris_center,.119-11.*pow(abs(f.x-iris_center),2.)),vec2(.015,.00136))*face;
			color*=1.-arch*(.061+.057*age)*(1.-closure);
		}
		if(lead_id>0){
			// Blend the lids into the cheeks across the moving orbital rim.
			float socket_skin=oval(f,vec2(iris_center,.116),vec2(.023,.012))*face;
			float lower_shadow=oval(f,vec2(iris_center,rim_y-.001),vec2(.016,.0014))*face;
			color*=1.+vec3(.194,.161,.14)*socket_skin-.091*lower_shadow;
			float rim_light=oval(f,vec2(iris_center,rim_y+.00084),vec2(.012,.00059));
			color+=vec3(.029,.014,.011)*face*(1.-closure)*rim_light;
			color*=1.+vec3(.093,-.027,-.024)*corner;
			float lower_crease=oval(f,vec2(.033,rim_y-.003),vec2(.012,.00084));
			color*=1.-lower_crease*face*(.071+.105*expression)*(1.-closure);
		}
		float tear=oval(f,vec2(iris_center+.002,rim_y+.0004),vec2(.008,.00041))*face*close*(1.-closure);
		color*=1.0-0.06*smoothstep(0.159,0.191,f.y);
		rough=clamp(0.62+0.10*pore-0.081*nose-0.039*forehead-0.068*sheen-0.091*lip+0.06*beard-0.16*wet-.043*effort.x,0.25,0.79);
		rough=clamp(rough-close*(.096*lower+.125*lid)+.017*channels+.086*dust-.038*soft_noise,.224,.81);
		// Skin below the chin receives diffuse light from the shirt.
		// The underside should not mirror sky at a grazing camera angle.
		float underside=1.-smoothstep(-.012,.056,rest.y);
		shine=(0.25+0.11*(nose+forehead+lip))*(1.-.77*underside);
		oil*=1.-.59*underside;
		if(lead_id==0){
			rough+=.047*lip+.044*forehead+.018*nose;
			float jaw=face*(1.-smoothstep(.025,.046,rest.y));
			oil*=1.-.43*jaw;
			rough+=.058*jaw;
		}
		if(lead_id==1)rough+=.049*lip+.034*forehead;
		if(lead_id==2){
			float hollow=oval(f,vec2(.026,.095),vec2(.022,.008))*face;
			// Retain the small, moving reflection on the ridge of the
			// nose. The planes alongside it have a much broader lobe.
			float plane=oval(f,vec2(.023,.074),vec2(.019,.015))*face;
			oil*=1.-.74*hollow-.33*plane;
			rough+=.041*plane;
			rough+=.09*hollow;
			float recess=oval(f,vec2(.008,.067),vec2(.013,.008))*face;
			rough+=.136*recess+.041*lip;
			shine*=1.-.72*recess;
		}
		float wrap=smoothstep(-0.68,0.84,dot(n,normalize(vec3(0.34,0.62,0.57))));
		bounce=color*art_color(vec3(.307,.254,.224))*(.66+.51*wrap);
		float pinna=ear*smoothstep(.015,.059,rest.y)*(1.-smoothstep(.102,.129,rest.y));
		bounce+=color*art_color(vec3(.23,.061,.042))*pinna;
		bounce+=skin*art_color(vec3(.136,.083,.063))*(1.13*socket+.31*cheek);
		bounce+=art_color(vec3(.32,.34,.37))*.46*tear;
		bounce+=skin*(.044*lower+.032*border)*close;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		skin_folds(f,face,close,pore,soft_noise,dx,dy,color,n);
		if(lead_id==0 && close>.02 && resident_tone.a>.5){
			// A modest secondary relief layer at conversation distance.
			// Reflect the sample for some identities to vary the crease pattern.
			vec2 uv_face=vec2(.5+rest.x/.192*(nuance.x<.0?-1.:1.),rest.y/.192);
			vec3 creases=texture(cast_relief,uv_face).rgb-.5;
			float weight=midface*plain_orbit*close*(1.-lip)*(.43+.51*age);
			float height_m=dot(creases.xy,vec2(.000066,.000071));
			vec3 tx=cross(dy,n);
			vec3 ty=cross(n,dx);
			float det=dot(dx,tx);
			n=normalize(n-weight*sign(det)*(dFdx(height_m)*tx+dFdy(height_m)*ty)/max(abs(det),1.e-10));
			rough+=weight*.103*creases.b;
		}
		if (lead_id==2) {
			// The downward-facing surface below the tip receives warm
			// diffuse light from the upper lip. Mask out both nostrils.
			float roll=oval(f,vec2(.0,.066),vec2(.0045,.0056))*face;
			float plane=oval(f,vec2(.0,.063),vec2(.0081,.0045))*face;
			vec3 bridge=normalize(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*vec3(.0,-.16,1.));
			n=normalize(mix(n,bridge,.53*roll));
			bounce+=performer_skin.rgb*vec3(1.,.746,.58)*(.225*roll+.081*plane);
		}
		if (lead_id > 0) {
			// Pores are in unposed head space. The grazing highlight rolls
			// over them as the actor turns, independently of skin pigment.
			vec2 coord = vec2(rest.x,rest.y+.29*rest.z)/.054;
			vec3 field = texture(follicles,coord).rgb;
			float patch_weight = (1.-smoothstep(.00014,.00091,footprint))*midface*(1.-.76*lip);
			if(lead_id==2)patch_weight*=.952;
			// High-pass bands from Lee Perry-Smith's Infinite scan. Blend away
			// from the eyelids and lip border so their own folds stay in place.
			vec2 atlas=vec2(.5+rest.x/.192,rest.y/.192);
			vec3 scan=texture(cast_relief,atlas).rgb-.5;
			float coverage=plain_orbit*(1.-lip)*(1.-.91*socket);
			coverage*=smoothstep(.014,.043,f.y)*(1.-smoothstep(.15,.18,f.y));
			float relief_mm = .054*field.r - .016*field.g;
			relief_mm += coverage*dot(scan.xy,lead_id==2?vec2(.085,.074):vec2(.094,.087));
			rough+=patch_weight*coverage*(.122*scan.z-.062*scan.y);
			color*=1.+patch_weight*coverage*.064*scan.y;
			vec3 tx = cross(dy,n);
			vec3 ty = cross(n,dx);
			float det = dot(dx,tx);
			vec3 slope = (dFdx(relief_mm)*tx + dFdy(relief_mm)*ty)*.001;
			n = normalize(n - slope*patch_weight*sign(det)/max(abs(det),1.e-10));
			rough += patch_weight*(.13*(field.b-.5)+.085*(.61-field.r));
			color *= 1.+patch_weight*.078*(field.r-.61);
			color *= 1.+cheek*vec3(.071,-.012,-.036)*(lead_id==2?.56:1.);
		}
		dermis(f,face,cheek,nose,ear,lip,socket,throat,soft_noise,pore,close,beard,
			n,VIEW,mat3(VIEW_MATRIX),UV,color,bounce,rough);
#endif
		if ((crop || long_style || fade_cut || curly || bangs) && rest.y>.012) {
			vec4 locks=comb(rest);
			locks=mix(locks,comb(rest+vec3(.0008,.0031,-.0017)),.25*close);
			float edge=hairline(rest)+.009*(locks.r-.5)+.006*(locks.b-.5)+.0026*soft_noise;
			if(curly || bangs || fade_cut || tied){
				edge=UV2.y+.005*(locks.b-.53)+.0036*(locks.r-.53)+.002*soft_noise;
				if(coiled){
					vec4 coils=texture(ringlets,vec2(atan(rest.x,rest.z+.00001)*1.36,rest.y*18.));
					locks=mix(locks,coils,.87);
					edge+=.006*(coils.r-.5);
				}
			}
			if(lead_id==1){
				float swept=smoothstep(.113,.188,rest.y);
				float contour=hairline(rest)+.0013*sin(133.*rest.x)+.00084*sin(411.*rest.x)+.0011;
				edge=mix(edge,contour,.72*swept);
			}
			float parting=(crop?1.-smoothstep(.00063,.0024,abs(divide(rest)+.0024*(locks.b-.5))):0.);
			parting*=smoothstep(.173,.204,rest.y)*smoothstep(-.01,.087,rest.z);
			float fade=mix(.026,.010,smoothstep(.093,.164,rest.y));
			if(fade_cut)fade*=1.04;
			if(tied)fade*=.84;
			if(bangs)fade*=.76;
			if(crop)fade*=lead_id==1?.91:1.16;
			if(lead_id==1)fade*=.83-.33*smoothstep(.16,.199,rest.y);
			float ink=smoothstep(-fade,fade*1.1,edge);
			float above_ear=lead_id==1?smoothstep(.106,.136,rest.y):smoothstep(.123,.144,rest.y);
			ink*=1.0-smoothstep(.073,.078,f.x)*(1.0-above_ear);
			ink*=smoothstep(.018,.044,f.y);
			ink*=.38+.62*smoothstep(.052,.145,rest.y);
			if(long_style && !tied){
				float forehead=smoothstep(.011,.073,rest.z)*(1.-smoothstep(.031,.069,f.x));
				ink*=smoothstep(.106,.161,rest.y)*(1.-.812*forehead*(1.-smoothstep(.157,.181,rest.y)));
			}
			if(lead_id==2 && !cap){
				// Soft baby hair beneath the separated locks. Vary the rooted
				// edge and bring it down over the temples beside the ears.
				float arch=rest.y-brow_fringe(rest)-.0024;
				// A short wispy transition follows comb direction along the
				// brow. Vary it in scalp coordinates so it stays put in wind.
				float part_x=rest.x-.017+.55*(rest.y-.166);
				float root_y=arch+.006*(locks.b-.5)+.005*(locks.r-.5);
				root_y+=.00121*sin(288.*rest.x+1.7)+.00084*cos(790.*rest.x);
				float fringe=smoothstep(-.0086,.0075,rest.y-root_y);
				float tuft=1.-smoothstep(.002,.009,abs(rest.y-arch));
				float growth=part_x+.179*abs(part_x)*sin((rest.y-.162)*76.)+.00028*sin(243.*part_x);
				float stems=pow(.5+.5*sin(growth*4850.+2.4*sin(804.*growth)+.92*sin(rest.x*1662.)),3.);
				stems*=1.-smoothstep(.00029,.0016,fwidth(growth));
				fringe=clamp(mix(.77,1.,smoothstep(.164,.177,rest.y))*fringe+tuft*(.246*stems-.038),.0,1.);
				float front=smoothstep(.046,.086,rest.z)*(1.-smoothstep(.055,.068,f.x));
				ink=mix(ink,fringe,front*.94);
			}
			ink=clamp(ink+ink*(1.0-ink)*1.81*(locks.a-.65),0.0,1.0);
			ink*=1.-parting*(lead_id==2?.046:.205);
			// Keep the scalp dark between the separated combs. Only
			// the narrow centre of the part should reveal the roots.
			if(lead_id==2 && !cap){
				float interior=smoothstep(.166,.183,rest.y)*smoothstep(.055,.089,rest.z);
				float gap=oval(f,vec2(.023,.183),vec2(.0021,.018));
				ink=mix(ink,.99-.094*gap,interior);
			}
			// Grey fibres follow the same direction as the undercoat. Let
			// individual pale tips break through the dark pigment.
			float grey=.34*locks.r+.66*locks.b;
			if(crop){
				float u=atan(rest.x,rest.z+.0001);
				float bend=.91*sin(rest.y*20.7-.23)+.38*sin(u*3.+rest.y*9.);
				vec4 brushed=texture(fibers,vec2(u*4.615+bend,rest.y*8.9));
				float blend=(1.-smoothstep(.152,.214,rest.y))*.58;
				locks=mix(locks,brushed,blend);
				grey=mix(grey,.61*brushed.r+.39*brushed.b,blend);
			}
			vec3 shaft=hair_tone(grey)*clamp(.41+1.12*locks.r+.34*(locks.b-.50),.39,1.65);
			color=mix(color,shaft*mix(.77,1.16,smoothstep(.11,.22,rest.y)),ink);
			n=normalize(n+cross(n,normalize(strand_axis))*(locks.g-.5)*.83*ink);
			glint=.64*locks.b+.59*locks.r-.12;
			bounce=mix(bounce,color*.18,ink);
			rough=mix(rough,.67-.12*wet,ink);
			filament=ink;
		}
	} else if (part==1) {
		// Measure the viewer relative to the cornea, including head turns.
		vec3 eye_view=normalize(VIEW*mat3(VIEW_MATRIX*MODEL_MATRIX));
		shade_eye(rest,closure,shadow,eye_view,mat3(MODEL_MATRIX),effort.z,color,bounce);
		rough=.216;
		shine=.414;
	} else if (part==5 && UV2.y>.5) {
		float side=smoothstep(.007,.026,abs(rest.x));
		if(lead_id==2)side=smoothstep(.006,.024,abs(rest.x));
		float depth=smoothstep(.03,.52,jaw_open);
		if(UV2.y>3.5){
			vec3 mucosa=art_color(vec3(.453,.158,.135));
			float centre=1.-smoothstep(.002,.007,abs(rest.x));
			float furrow=1.-smoothstep(.0002,.00156,abs(rest.x));
			float rim=smoothstep(.002,.012,abs(rest.x));
			color=mucosa*(.59+.25*UV.y-.063*centre-.163*furrow-.24*rim)*depth;
			bounce=color*.09;
			shine=.17;
			rough=.52;
		}else if(UV2.y>2.5){
			color=art_color(vec3(.145,.041,.054));
			rough=.94;
			shine=.0;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
			// Warm light scattered back from inside the mouth. Preserve
			// the shadow directly behind the enamel and at both corners.
			float floor_light=oval(UV,vec2(.5,.449),vec2(.219,.163));
			bounce=vec3(.048,.0085,.011)*(.18+.82*floor_light)*depth;
#endif
		}else{
			float upper=1.-step(1.5,UV2.y);
			float contact=smoothstep(.29,.51,abs(UV.x-.5));
			float edge=1.-smoothstep(.0,.22,UV.y);
			float root=smoothstep(.21,.84,UV.y);
			float exposure=smoothstep(.06,.387,max(jaw_open,.48*expression));
			float shadow=(.175+.544*exposure+.181*depth)*(.365+.635*upper)*(1.-.61*side);
			shadow*=1.-.51*root-.096*contact;
			vec3 ivory=art_color(mix(vec3(.907,.852,.759),vec3(.853,.854,.809),edge*.76));
			if(lead_id==2){
				// Keep the upper teeth under the lip even in direct sun.
				shadow=mix(shadow,.773-.388*side-.17*root-.027*contact,upper*exposure*.94);
				float arch=smoothstep(.003,.024,abs(rest.x));
				float shade=.836-.038*arch-.146*smoothstep(.36,.71,UV.y);
				// Compatibility works in sRGB. Convert this attenuation
				// before applying it to already dark side teeth.
				shadow*=OUTPUT_IS_SRGB?pow(shade,.455):shade;
			}
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
			// Oral shadow extends down each interdental contact. The centres
			// are ivory and the thin edges transmit a little more cool light.
			shadow*=.98-.17*contact-.155*side-.21*root;
			if(lead_id>0){
				float margin=smoothstep(.27,.5,abs(UV.x-.5));
				shadow*=1.-.09*margin-.13*edge*margin-.18*side;
				ivory*=.966+.031*exp(-pow(abs(UV.x-.52)*5.,2.));
			}
			// Each leading tooth has its own UV island. Roll the colour
			// around the enamel instead of shading the row as one plate.
			vec3 layer=texture(dental_layer,vec2(UV.x,1.-UV.y)).rgb;
			float warmth=layer.r-.56;
			ivory*=vec3(1.112,1.018,.934)+vec3(.163,.082,-.043)*warmth;
			ivory*=1.+.078*(layer.g-.51);
			ivory=mix(ivory,ivory*vec3(.81,.898,1.042),layer.b);
			shadow*=1.+.209*warmth-.083*contact*layer.b;
#endif
			if(lead_id>0){
				// Thin incisal edges transmit cool light. Warmer dentin
				// deepens under the lip, especially beside the canines.
				float lateral=smoothstep(.008,.022,abs(rest.x));
				float glaze=1.-smoothstep(.005,.18,UV.y+.048*contact);
				ivory=mix(ivory,ivory*vec3(.812,.926,1.089),glaze*.57);
				ivory*=1.-vec3(.042,.069,.105)*lateral;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
				shadow*=1.-.14*root-.054*side-.056*upper;
#else
				// Preserve translucent enamel on the receding arch in
				// Compatibility's gamma-encoded lighting path.
				shadow*=.972+.29*side*upper;
#endif
			}
			color=ivory*shadow;
			bounce=color*art_color(vec3(.48,.44,.41));
			if(lead_id>0)bounce+=color*vec3(.107,.097,.09)*upper*exposure;
			rough=.357;
			shine=.31;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
			rough+=.095*(layer.g-.51)-.068*layer.b;
			shine+=.048*layer.b;
#endif
		}
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		if(UV2.y>3.5)bounce+=color*(.19+.24*UV.y);
#endif
	} else if (part==5) {
		// A narrow lip shadow rolls over the enamel when the jaw opens.
		// Separate the gum line from the lower incisors, even in the sun.
		vec3 dental=texture(enamel,UV).rgb;
		float enamel_mask=1.-smoothstep(.09,.22,dental.r-dental.g);
		float upper=smoothstep(.0365,.0383,rest.y);
		float arch=abs(rest.x)+.0025*smoothstep(.016,.023,abs(rest.x));
		float corner=smoothstep(.009,.027,arch);
		float w=mix(.00585,.0088,upper);
		float edge=abs(fract(arch/w+.5)-.5);
		float seam=1.-smoothstep(.012,.081+.25*fwidth(arch/w),edge);
		float glaze=.85+.19*dental.r-.11*seam;
		float highlight=1.-smoothstep(.039,.046+expression*.003,rest.y);
		float light=mix(.14,.885,upper)*(.56+.44*highlight)*(1.-.54*corner);
		vec3 ivory=mix(art_color(vec3(.94,.91,.869)),dental,.29);
		color=mix(dental*.35,ivory*glaze,enamel_mask)*light;
		bounce=color*art_color(vec3(.29,.246,.218));
		rough=.363;
	} else {
		vec3 hair=hair_tone(UV2.y);
		if(lead_id==2 && root_depth<.012){
			// The cut tapers into rooted strands along the sweep.
			// Discard along the fibre texture rather than a hard silhouette.
			vec4 fan=texture(fibers,vec2(UV.x*27.13,UV.y*4.1));
			float growth=smoothstep(-.005,.006,root_depth);
			if(root_depth<-.005 || fan.a*.58+fan.r*.42<.99-growth)discard;
			hair=mix(hair,art_color(vec3(.298,.187,.143)),.41*(1.-growth));
		}
		if(lead_id>0 && (part==8 || part==9) && cavity>1.5){
			if(cap)discard;
			float root=1.-smoothstep(.02,.47,UV.y);
			float seed=UV2.y;
			vec3 tint=lead_id==2?vec3(.477,.312,.254):vec3(.487,.341,.28);
			color=mix(hair*(.76+seed*.82),art_color(tint),(.39+.51*seed)*(.47+.53*root));
			glint=.18+.24*seed;
			rough=.691;
		} else if(part==9){
			float t=UV.y;
			float strand=UV2.y;
			vec4 grain=texture(fibers,vec2(.056*UV.x+strand,.31*t+.62*strand));
			float root=1.-smoothstep(.0,.22,t);
			float edge=abs(UV.x-.5)*1.47+.16*t-.024+.4*root;
			if(grain.a<edge || (t<.24 && grain.a<.79-1.45*t)){discard;}
			if(lead_id==1 && rest.z>.051 && rest.y<.206){
				float trim=hairline(rest);
				if(trim<.004 && strand<.61+.28*grain.g)discard;
				if(trim<-.005+.005*strand+.0015*(grain.g-.5)){discard;}
			}
			float fleck=clamp(.34+.83*strand+.95*grain.r-.18*grain.b,.31,1.76);
			float lightness=.81+.233*smoothstep(.21,.82,t)+.379*root;
			color=hair*fleck*lightness;
			color=mix(color,art_color(vec3(.51,.334,.211)),(lead_id==1?.18:.52)*root*smoothstep(.06,.094,rest.z));
			glint=.27*grain.r+.41*strand+.13*grain.b;
			rough=.671;
		} else if (part==10) {
			vec3 band=art_color(mix(vec3(.087,.075,.092),vec3(.378,.122,.184),phase));
			color=band*(.93+.095*cos(UV.x*TAU*64.));
			rough=.77;
		} else if (part==3 && (bangs || fade_cut || curly || tied)) {
			// UV follows the swept columns of the fitted hair shell.
			float angle=UV.x*TAU;
			float turns=(tied && rest.z<-.12)?6.:17.;
			float flow=UV.x*turns+.091*sin(8.*angle+6.4*UV.y);
			flow+=.042*sin(24.*angle+11.*UV.y);
			float bundle=sin(31.*angle+1.56*sin(13.*angle+4.*UV.y)+UV.y*4.);
			if(coiled)flow+=.21*sin(177.*UV.y+31.*angle)+.16*cos(38.*angle-214.*UV.y);
			vec4 fibre=texture(fibers,vec2(flow,UV.y*1.89));
			vec4 fine=texture(fibers,vec2(1.73*flow+.13*UV.y,UV.y*4.31));
			float cut=.0018*(1.+1.32*(fibre.b-.5)+.47*bundle+.49*(fine.r-.5));
			if(bangs || tied || (fade_cut && !coiled)){
				float edge=smoothstep(.048,.099,rest.z);
				cut+=edge*(.0009+.0048*fibre.r+.0023*fine.b+.00135*bundle);
			}
			if(UV2.y<cut){discard;}
			float highlight=.72*fibre.r+.46*fine.r+.23*fibre.b-.19;
			if(coiled){
				vec2 radial=vec2(atan(rest.x,rest.z+.00001)*1.43,rest.y*17.4);
				vec4 side=texture(ringlets,radial);
				vec4 top=texture(ringlets,rest.xz*17.4);
				vec4 curls=mix(side,top,smoothstep(.177,.224,rest.y));
				highlight=.19*highlight+.91*curls.r+.42*(curls.a-.61);
				vec3 axis=normalize(strand_axis+.001);
				n=normalize(n+axis*(curls.g-.5)*1.78+cross(n,axis)*(curls.b-.5)*1.78);
				bundle=curls.a-.41;
				fibre.b=curls.a;
				fine.r=curls.r;
			}
			float depth=.71+.23*smoothstep(.004,.059,UV2.y)+.08*bundle;
			if(!coiled){
				float group=sin(angle*13.+.84*sin(7.*angle)+5.*UV.y);
				depth+=.106*group+.096*bundle;
				highlight+=.234*(fine.b-.5);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
				vec3 shafts=texture(strand_map,vec2(flow*3.19,UV.y*3.7)).rgb-.5;
				highlight+=.51*shafts.r+.28*shafts.b;
				n=normalize(n+.193*shafts.g*cross(n,normalize(strand_axis+.00001)));
#endif
			}
			color=hair*depth*clamp(.44+1.11*highlight,.28,1.59);
			glint=clamp(.64*fibre.b+.53*fine.r-.17+.12*bundle,.0,1.);
			n=normalize(n+cross(n,normalize(strand_axis))*((fibre.g-.5)*.89+(fine.g-.5)*.34));
			rough=.61+.084*fine.b;
		} else if (part==3) {
			// The side part and every fall of hair have their own growth
			// direction. Map two scales of fine strands along those curves.
			float across=UV.x;
			float down=UV.y;
			float w=across*327.+1.05*sin(79.*across)+1.61*down;
			float weft=sin(w)+.36*sin(w*2.164+down*3.)+.29*sin(w*5.271);
			float flow=across+.0008*sin(w*2.12+down*7.)+.00076*sin(down*11.+across*61.);
			vec4 group=texture(fibers,vec2(flow*13.71,down*2.72));
			vec4 fibre=texture(fibers,vec2(flow*36.36+.025*weft,down*6.8));
			float threads=(group.r-.5)*1.11+(fibre.r-.5)*.93+(group.b-.5)*.53;
			float gloss=smoothstep(.001,.12,down);
			float tint=mix(.65,1.043,UV2.y)*(.85+.23*gloss);
			if(lead_id==1){
				// Blend the root of each fan into the scalp with the same
				// filtered strand field that supplies the colour variation.
				float start=hairline(rest);
				float feather=smoothstep(-.003,.014,start);
				if(down<.24 && start<.0025+.009*(group.a-.34)+.007*(fibre.b-.45))discard;
				tint*=1.35-.37*feather;
				// Feather into the tinted scalp along the entire temple.
				float roots=smoothstep(.004,.019,start);
				float veil=group.b*.53+group.a*.31+fibre.r*.16;
				if(start<.018 && veil<.63-.47*roots)discard;
			}
			float end=smoothstep(.883,1.,down);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
			// Brush along the growth UV on the solid underlayer. Break up
			// the large, polished bands without adding geometric strands.
			vec3 cuticle=texture(strand_map,vec2(3.63*flow,1.37*down+UV2.y)).rgb-.5;
			threads=.78*threads+.61*cuticle.x;
			tint*=1.+.23*cuticle.z;
			if(lead_id==2)end=smoothstep(.816+.038*group.r,.997,down);
#endif
			if(end>.0 && group.a+fibre.r*.5<.99*end) {discard;}
			color=hair*clamp(1.+.89*threads+.07*weft,.48,1.88)*tint;
			if(lead_id==2 && rest.z>.073 && rest.y>.14){
				float start=1.-smoothstep(.0,.092,down);
				color=mix(color,art_color(vec3(.218,.142,.126)),start*(.27+.42*group.b));
			}
			vec3 lateral=normalize(cross(n,normalize(strand_axis))+.0001);
			n=normalize(n+lateral*((group.g-.5)*.51+(fibre.g-.5)*.294+.038*weft));
			glint=clamp(.05+.54*group.b+.48*fibre.r+.133*weft,.0,1.);
			rough=.591+.146*fibre.r;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
			n=normalize(n+lateral*.26*cuticle.y);
			glint=clamp(glint+.43*cuticle.z+.215*cuticle.x,.0,1.);
			rough-=.061+.119*cuticle.z;
#endif
		} else if (part==8) {
			float tip=UV.y;
			vec2 tex=vec2(UV2.y+.056*UV.x,.26*tip+UV2.y*.31);
			vec4 fine=texture(fibers,tex);
			if(fine.a<.049+abs(UV.x-.5)*.81+.161*tip && cavity<2.5) {discard;}
			color=hair*(.29+.72*fine.r+.61*UV2.y)*(.72+.251*smoothstep(.0,.7,tip));
			if(coiled && bangs){
				vec4 curl=texture(ringlets,vec2(UV2.y+UV.x*.13,UV.y*.7));
				color*=.51+.66*curl.r;
			}
			glint=.27*fine.b+.29*UV2.y;
			rough=.66;
			if(cavity>2.5){
				// Single fine hairs taper in the mesh. Blend their tips
				// toward the warm reflected light from the forehead.
				if(cap)discard;
				color=mix(hair*(.7+.68*UV2.y),resident_tone.rgb,
					(.042+.181*UV2.y)*smoothstep(.21,1.,tip));
				glint=.28+.35*UV2.y;
			}
		} else if (part==6) {
			float t=UV.y;
			vec2 tuft=vec2(UV2.y+.046*UV.x,.20*t+UV2.y*.17);
			vec4 filament_map=texture(fibers,tuft);
			float limit=abs(UV.x-.5)*1.12+.31*t;
			if (long_style) {
				limit+=.14*t+.117;
				if (rest.z>.044 && rest.y>.133 && UV2.y<.932) {discard;}
			}
			if(fade_cut && fade_border(rest)<.018+.008*UV2.y) {discard;}
			if(fade_cut && rest.y<.197 && abs(rest.x)>.055 && rest.z>-.047) {discard;}
			if(bangs || fade_cut)limit+=.273+.236*t;
			if(bangs && rest.y<.194 && (rest.z>.042 || abs(rest.x)>.05 || rest.y<.059)) {discard;}
			if(curly && fade_border(rest)<-.004) {discard;}
			if (crop) limit+=.206*t+.225*(1.-smoothstep(.145,.218,rest.y));
			if(crop && rest.y<.172 && abs(rest.x)>.058){discard;}
			if(filament_map.a<limit || filament_map.r<.11+.27*t) {discard;}
			if(crop){
				if (hairline(rest)<(.014+.008*t)*UV2.y) {discard;}
				if (abs(rest.x)>.062 && rest.y<.202 && rest.z>-.046 && UV2.y<.87) {discard;}
				if (abs(divide(rest))<.002*volume(rest)) {discard;}
			}
			color=hair*(.56+UV2.y*.32+filament_map.r*.77)*(.80+.33*smoothstep(.0,.46,t));
			if(long_style)color*=.723;
			if(curly)color*=.79;
			if(bangs || fade_cut)color*=.885;
			glint=UV2.y*.5+filament_map.b*.44;
			rough=.62;
		} else {
			// Individual hairs are actual tapered geometry in the eye sockets.
			color=mix(hair*0.57,art_color(vec3(.165,.099,.065)),0.39);
			if(part==4){
				float lower=1.-smoothstep(.109,.114,rest.y);
				color=mix(color*.38,art_color(vec3(.525,.32,.26)),.84*lower);
				if(lead_id==2)color=mix(color,art_color(vec3(.493,.304,.24)),.19+.79*lower);
				if(lead_id==1){
					vec3 lash=mix(vec3(.229,.141,.114),vec3(.418,.265,.186),lower);
					color=art_color(lash)*(.81+.37*UV.y+.31*UV2.y);
				}
			}
			if(part==7) {
				if(beard_shape>0){
					float zone=beard_region(rest);
					if(zone<.081+.82*UV2.y || footprint>(lead_id==1?.0005:.0012)+.001*UV2.y){discard;}
					color=beard_ink(hair,fract(UV2.y*131.13))*(.695+.498*UV2.y+.449*UV.y);
					if(lead_id==1)color=mix(color,art_color(vec3(.566,.388,.301)),.59);
					else color=mix(color,resident_tone.rgb,.087+.277*(1.-zone));
				}else{
					if(footprint>.00016+.00026*UV2.y || stubble<.078){discard;}
					color=mix(hair,art_color(mix(vec3(.627,.413,.333),vec3(.264,.173,.125),skin_depth)),.55+UV2.y*.29);
				}
			}
			color*=0.75+0.38*UV.y+0.4*UV2.y;
			if(part==7)color=mix(color,art_color(vec3(.36,.23,.18)),.29);
			if(part==2) {
				float taper=1.-smoothstep(.037,.055,abs(rest.x));
				color=mix(color,art_color(vec3(.52,.354,.256)),.282+.216*UV2.y+.082*(1.-taper));
				color*=.92+.33*UV.y;
				if(lead_id==2){
					if(fract(UV2.y*71.88+.186)>brow_density)discard;
					// Dark brown shafts with a lighter tip, rooted in the
					// same curved shadow as the distant eyebrow.
					vec3 brow=mix(art_color(vec3(.15,.093,.078)),art_color(vec3(.292,.188,.155)),UV.y);
					color=mix(color,brow,.88);
					color*=.86+.41*fract(UV2.y*55.92);
				}
				if(lead_id==0){
					// Drop entire hairs at the seed, never individual pixels.
					if(fract(UV2.y*37.51+.421)>brow_density){discard;}
					vec3 root=art_color(mix(vec3(.617,.424,.328),vec3(.284,.184,.129),skin_depth));
					color=mix(color,root,(.44+.46*UV2.y)*soft_brow);
					vec3 ink=mix(hair*.51,art_color(vec3(.167,.127,.103)),.53);
					color=mix(color,ink,.52+.13*skin_depth);
				}
				if(lead_id==1){
					vec3 fibre=mix(vec3(.189,.119,.083),vec3(.41,.285,.211),UV2.y);
					color=art_color(fibre)*(.83+.43*UV.y+.14*(1.-taper));
				}
			}
			rough=0.77;
		}
		rough-=wet*0.13;
		if(part==2 || part==4)n=faceforward(n,-VIEW,n);
		if (part==3 || part==6 || part==8 || part==9) {
			vec3 normal=n;
			n=faceforward(normal,-VIEW,normal);
		}
		bounce=color*.19;
		shine=0.18;
		if(part==7 && lead_id==1){
			shine=.045;
			rough=.85;
			bounce*=.51;
		}
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		if(part==3 || part==6 || part==8 || part==9) {
			// Sky sheen runs across the locks. Thin flyaways transmit more
			// of the low sun than the mass of the hair.
			float rim=pow(1.-clamp(dot(n,VIEW),.0,1.),3.);
			vec3 axis=normalize(strand_axis+vec3(.00001));
			float glimmer=dot(axis,normalize(VIEW+VIEW_MATRIX[1].xyz))+.32*(glint-.5);
			float band=exp(-glimmer*glimmer*17.)*(.28+.82*glint);
			float back=clamp(.37-.63*dot(mat3(VIEW_MATRIX)*gas_sun.xyz,VIEW),.0,1.);
			float scatter=(part==3?.054:.104)*back*rim;
			if(long_style && part==8)scatter*=.38;
			bounce=color*.075+(.24+.76*gas_sun.w)*(.019*band*vec3(.83,.87,1.)+
				vec3(1.,.56,.26)*scatter*(.51+glint));
			bounce+=street_reflection(n,VIEW,mat3(VIEW_MATRIX),gas_sun.w,wet)*(.29+.86*glint)*(long_style?.48:1.);
			if(lead_id==0 && !coiled){
				vec3 light=mat3(VIEW_MATRIX)*vec3(-.81,.49,-.31);
				float tilt=dot(axis,normalize(VIEW+light))+.22*(glint-.48);
				float silk=exp(-33.*(tilt+.084)*(tilt+.084));
				float edge=pow(1.-clamp(dot(n,VIEW),.0,1.),2.);
				float lamp=max(.0,dot(n,light));
				bounce+=vec3(.057,.044,.037)*silk*(.36+.57*glint)*(.25+.76*lamp);
				bounce+=vec3(.34,.145,.051)*lamp*edge*glint*(.68+.58*wet);
			}
			if(lead_id>0){
				// Two anisotropic lobes separate warm transmitted light from
				// the cool surface reflection. Both move along each guide.
				float dark=1.-clamp(gas_sun.w,.0,1.);
				vec3 light=normalize(mat3(VIEW_MATRIX)*vec3(-.83,.42,-.37));
				float tilted=dot(axis,normalize(VIEW+light))+.117*(glint-.5);
				float silk=exp(-46.*(tilted+.075)*(tilted+.075));
				float amber=exp(-19.*(tilted-.145)*(tilted-.145));
				float edge=pow(1.-clamp(dot(n,VIEW),.0,1.),1.62);
				float lamp=max(.0,dot(n,light));
				float fibre=part==3?.67:1.;
				float intensity=(.31+.98*glint)*fibre*(.69+.41*wet);
				if(lead_id==1){
					float arch=smoothstep(.16,.21,rest.y)*smoothstep(.006,.088,rest.z);
					float slope=dot(axis,normalize(VIEW+mat3(VIEW_MATRIX)*vec3(-.46,.78,.42)))+.123*(glint-.49);
					vec3 sheen=vec3(.072,.055,.039)*exp(-42.*slope*slope);
					bounce+=arch*sheen*intensity*(.45+glint);
				}
				bounce+=intensity*(vec3(.058,.063,.087)*silk*(.36+.64*lamp)
					+vec3(.185,.077,.024)*amber*(.39+1.25*dark)*(.09+edge)*(.31+1.64*lamp));
				bounce+=intensity*vec3(1.,.378,.107)*edge*lamp*(.146+1.65*dark);
			}
			color*=.81+.31*glint;
			if(lead_id==2) {
				color*=vec3(1.041,.939,.957)*(.84+.42*glint);
				if(cavity< -1.5){
					// Bounce from the shoulder softens the outer wave.
					bounce+=vec3(.016,.009,.006)*(.39+glint)*(.52+.48*gas_sun.w);
				}
				// Absorb scattered light between dark locks, while leaving
				// a warmer reflected line on the silhouette at sunset.
				bounce*=mix(.91,1.12,rim)*(.82+.39*glint);
				// Blend the first millimetres of the comb into the fine
				// growth on the forehead, leaving the long ends dark.
				float arch=.169-.032*smoothstep(.012,.060,f.x)+.004*smoothstep(.0,.04,rest.x);
				float fringe=smoothstep(.074,.097,rest.z)*(1.-smoothstep(.046,.064,f.x));
				float roots=fringe*oval(vec2(f.x,rest.y),vec2(f.x,arch),vec2(.015,.008));
				float highlight=pow(clamp(glint,.0,1.),2.);
				color=mix(color,art_color(vec3(.337,.202,.155)),roots*(.24+.432*highlight));
				bounce+=roots*vec3(.024,.011,.008);
			}
			float root=part==3?smoothstep(.144,.212,rest.y):1.-smoothstep(.0,.19,UV.y);
			color*=1.-.22*root;
		}
#endif
		if((part==3 || part==8 || part==9) && strand_light.a>.05){
			// Sky illumination and camera-facing scatter have different
			// escape paths through the comb. Preserve gaps in the part.
			float ambient=clamp(strand_light.a+.91*dot(strand_light.xyz,VIEW_MATRIX[1].xyz),.0,1.);
			float escape=clamp(strand_light.a+1.45*dot(strand_light.xyz,VIEW),.0,1.);
			float lightness=.54+.66*strand_light.a+.23*ambient;
			color*=lightness*(1.-.14*wet);
			bounce*=.211+.71*ambient+.57*escape;
			rough=clamp(rough+.141*(1.-escape)-.054*wet,.29,.87);
			shine*=.38+.72*escape;
		}
	}
	// The back wall only covers the centre at oblique angles. Use
	// the separate inner mouth island for the side walls, including
	// its front-facing patches. Keep normal skin outside the opening.
	bool inner_cheek=lead_id==0 && UV.y>.85 && rest.z>.012 && abs(rest.x)<.045
		&& abs(rest.y-mouth_height)<.035;
	if(part==0 && (inner_cheek || (!FRONT_FACING && rest.z>.062 && rest.y<.079 && lead_id>0))){
		color=inner_cheek?art_color(vec3(.146,.043,.056)):art_color(vec3(.092,.022,.033));
		bounce=color*(inner_cheek?.58:.17);
		oil=0.;
		filament=0.;
		shine=0.;
	}
	NORMAL=n;
	ALBEDO=max(color,vec3(0.0));
	EMISSION=bounce;
	ROUGHNESS=rough;
	SPECULAR=shine;
}

void light() {
	vec3 n=normalize(NORMAL);
	float nl=dot(n,LIGHT);
	vec3 incident=LIGHT_COLOR*ATTENUATION/PI;
	vec3 h=normalize(VIEW+LIGHT);
	float alignment=clamp(dot(n,h),0.0,1.0);
	vec3 diffuse=vec3(max(nl,0.0));
	float spec=0.0;
	if(part==0) {
		// Red light penetrates farther at the terminator. A broad response
		// from dry skin sits below a tighter, oil-sensitive highlight.
		vec3 scatter=vec3(0.345,0.226,0.185);
		diffuse=0.75*max(vec3(0.0),(vec3(nl)+scatter)/(1.0+scatter));
		float rim=pow(1.0-clamp(dot(n,VIEW),0.0,1.0),4.0);
		spec=pow(alignment,16.0)*0.026+pow(alignment,mix(166.0,55.0,ROUGHNESS))*(0.18+rim*0.59)*(1.0-ROUGHNESS);
		spec*=max(nl,0.0)*oil*cavity*(lead_id==1?.87:(lead_id==0?.734:.91));
		// Fine cheek hair picks up side and back light at grazing angles.
		float fuzz=pow(1.-clamp(dot(n,VIEW),.0,1.),3.);
		float exposed=smoothstep(-.012,.061,rest.y);
		spec+=.084*fuzz*smoothstep(-.56,.08,nl)*cavity*(.13+.87*exposed)*step(.001,oil);
		if(filament>.001){
			vec3 tangent=normalize(strand_axis-n*dot(n,strand_axis)+vec3(.00001));
			float band=dot(tangent,h)+.045+.38*(glint-.50);
			float satin=exp(-band*band*36.0);
			spec=mix(spec,(.002+.029*satin)*max(nl,0.0)*(.27+1.26*glint),filament);
			diffuse=mix(diffuse,vec3(.25+.56*max(nl,.0)),filament);
		}
	} else if (part==3 || part==6 || part==8 || part==9) {
		vec3 tangent=normalize(strand_axis-n*dot(n,strand_axis)+vec3(.00001));
		float band=dot(tangent,h)+.045+.38*(glint-.50);
		float satin=exp(-band*band*(curly?10.0:36.0));
		float shift=band-.22-.14*(glint-.5);
		float secondary=exp(-shift*shift*16.);
		float edge=pow(1.-clamp(dot(n,VIEW),.0,1.),3.);
		spec=(.001+.036*satin+.011*secondary+.004*pow(alignment,29.))*(.09+.91*max(nl,.0))*(.28+1.34*glint);
		spec+=edge*.058*(.28+glint)*max(.0,.53-nl);
		if(long_style)spec*=tied?.66:(part==8?.27:.54);
		if(part==9)spec*=.98;
		if(strand_light.a>.05){
			// A narrow surface lobe and warmer internal return. Resolve
			// transmission separately when light and camera lie on opposite
			// sides of a strand. The whole response rotates with the head.
			float incident_light=clamp(strand_light.a+1.79*dot(strand_light.xyz,LIGHT),.0,1.);
			float through=1.-smoothstep(-.87,.04,dot(LIGHT,VIEW));
			float slant=dot(tangent,LIGHT);
			float width=sqrt(max(.001,1.-slant*slant));
			float gloss=clamp(glint,.0,1.);
			float offset=dot(tangent,h)+.32*(gloss-.49);
			float outer=offset+.082;
			float inner=offset-.164;
			float reflectance=exp(-outer*outer*(98.+67.*reaction.z));
			float returned=exp(-inner*inner*31.);
			float fibres=part==3?.227:(part==8?.67:.833);
			float fine=.13+gloss*(.41+.983*gloss);
			float intensity=fine*width*fibres*incident_light;
			float transmission=dot(tangent,VIEW)+slant;
			float warmth=exp(-10.*transmission*transmission)*through;
			vec3 sheen=vec3(1.,.94,.91)*reflectance*.091+vec3(.063,.038,.023)*returned;
			sheen+=vec3(.198,.081,.032)*warmth*(.34+.66*edge);
			SPECULAR_LIGHT+=incident*intensity*sheen*(.47+.53*max(.0,nl));
			spec*=.36+.33*incident_light;
			diffuse*=.48+.61*incident_light+.19*width;
		}
		if(coiled)spec*=.372;
		if(bangs || fade_cut)spec*=.814;
		diffuse=vec3(0.33+0.53*max(nl,0.0));
	} else {
		if(part==5)diffuse*=.74;
		if(part==2)diffuse=vec3(.25+.64*max(nl,0.0));
		if(part==7)diffuse=vec3(.39+.45*max(nl,0.0));
		spec=part==1?0.113*pow(alignment,178.0):0.012*pow(alignment,20.0);
	}
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	DIFFUSE_LIGHT += ALBEDO*incident*diffuse;
#else
	DIFFUSE_LIGHT += incident*diffuse;
#endif
	SPECULAR_LIGHT+=incident*spec;
}
