shader_type spatial;
#include "res://scripts/bodywork.gdshaderinc"
#include "res://scripts/broken_optic.gdshaderinc"
global uniform vec4 gas_sun;
uniform bool imported_tail=false;
uniform bool lit=false;
uniform bool braking=false;
uniform bool reversing=false;
uniform float signal_side=0.;
varying vec3 chassis;
varying vec3 direction;

void vertex(){
	chassis=chassis_point(VERTEX,true);
	VERTEX=crush(VERTEX,true);
	// Local optical axes in the same space as the chassis, including
	// bank, pitch and open mirror repeaters.
	vec3 sight=transpose(mat3(MODELVIEW_MATRIX))*(-(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz);
	direction=normalize(vec3(-sight.z,sight.y,sight.x));
}

void fragment(){
	float x=abs(chassis.x);
	vec2 p=vec2(x,chassis.y);
	float pixel=max(length(dFdx(chassis)),length(dFdy(chassis)));
	float near_detail=1.-smoothstep(.002,.011,pixel);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	float film=1.-smoothstep(.005,.145,abs(ray.y-.147));
	float top=smoothstep(.08,.79,ray.y);
	float zenith=pow(max(0.,dot(ray,gas_sun.xyz)),96.);
	float sky=.06+.94*clamp(gas_sun.w,0.,1.);
	vec3 sky_tint=vec3(.65,.79,.985);
	vec3 ruby=vec3(1.,.014,.018);
	vec3 white=vec3(.84,.935,1.);
	vec3 amber=vec3(1.,.212,.012);
	// The Blender exporter preserves the local coordinates of each
	// optical component. The lower detail models share island zero.
	int part=int(floor(UV.x*.25+.5));
	vec2 uv=UV-vec2(float(part)*4.,0.);
	float uv_pixel=max(length(dFdx(uv)),length(dFdy(uv)));
	float close=1.-smoothstep(.055,.48,uv_pixel);
	float radial=length(uv);
	float rim=1.-clamp(abs(dot(VIEW,NORMAL)),0.,1.);
	float glint=(.147*film+.088*top+.62*zenith)*sky;
	// Refraction shifts the image of the reflector, while the bright
	// spots on the outside stay on the surface of the cover.
	vec2 view=direction.xy;
	vec2 xy=p+view*.004;
	vec2 cell=fract(xy*vec2(99.,141.))-.5;
	float prism=1.-smoothstep(.18,.6,abs(cell.x)+abs(cell.y)*.66);
	float fillet=.5+.5*cos((xy.x+.063*xy.y)*3184.)*cos(xy.y*627.);
	float flute=.5+.5*cos(xy.x*1480.+xy.y*92.);
	float guide=mix(.79,.51+.15*prism+.24*flute+.16*fillet,near_detail);
	vec3 coat=sky_tint*glint*(.55+rim*.55);
	vec3 base;
	vec3 light;
	float gloss=.185;
	bool flash=signal_side*chassis.x>0.;
	if(part==2||part==11){
		// Convex dipped-beam lens with concave internal reflector,
		// lower light shield and a directional caustic behind the glass.
		vec2 inner=uv-view*.29*(1.-min(1.,radial)*.63);
		float r=length(inner);
		float focus=1.-smoothstep(.12,.72,r);
		float ring=1.-smoothstep(.014,.099,abs(r-.70));
		float cutoff=smoothstep(-.091,.014,inner.y+.09+.113*inner.x);
		float flare=.5+.5*cos(23.*r-4.*inner.y);
		float facets=.5+.5*cos(atan(inner.y,inner.x+.0001)*20.);
		float metal=mix(.26,ring*(.14+.29*facets)+.55*cutoff*flare*(1.-focus),close);
		vec3 bowl=mix(vec3(.019,.03,.052),vec3(.27,.347,.48),metal);
		bowl*=.65+.35*smoothstep(-.27,.02,inner.y);
		base=bowl*(.31+.5*top);
		light=bowl*(.182+.27*top)*sky+white*(.006+.049*metal)*sky;
		float edge=1.-smoothstep(.73,1.02,radial);
		float direct=smoothstep(.60,.995,-direction.z);
		float flux=mix(.082,.076+1.18*focus+.224*metal+.42*cutoff,edge);
		if(part==11){
			// The three touring projectors have a cold outer ring, a dark
			// shield in the lower bowl and an intense, directional core.
			float iris=1.-smoothstep(.56,.79,radial);
			float shield=.032+.968*smoothstep(-.11,.045,inner.y+.102*inner.x);
			float edge_light=ring*(.37+.63*facets)*close;
			float lens=iris*(.046+.51*shield+.78*focus);
			light+=vec3(.235,.417,.644)*(.068*lens+.184*edge_light)*sky;
			if(lit){
				float beam=mix(.86,lens+.096*edge_light,close);
				light+=white*(1.26+1.37*direct)*beam+vec3(.05,.127,.225)*edge_light;
				light+=vec3(.075,.159,.27)*iris*(1.-shield)*close;
			}
		}else if(lit)light+=white*(1.68+5.05*direct)*mix(.74,flux,close);
		coat*=1.62;
		gloss=.126;
	}else if(part==3||part==6){
		// Separate amber and reverse chambers, including the repeater
		// in each mirror. The other elements keep their assigned colour.
		float facets=mix(.76,.45+.33*prism+.31*flute,near_detail);
		float edge=1.-.67*smoothstep(.65,1.05,max(abs(uv.x),abs(uv.y)));
		bool turn=part==3;
		bool live=turn?flash:reversing;
		base=(turn?vec3(.168,.089,.035):vec3(.21,.26,.31))*edge*facets;
		light=sky*vec3(.13,.147,.17)*facets*edge;
		if(live)light+=(turn?amber:white)*guide*edge*(turn?4.65:3.08);
		coat+=sky*.086*sky_tint*near_detail*(flute*.66+.19*prism);
	}else if(part==12||part==13){
		// The red guide and four inset stop chambers have separate
		// reflectors. Keep a ruby border even when the centre clips.
		bool pipe=part==12;
		float border=1.-smoothstep(.46,.97,max(abs(uv.x),abs(uv.y)));
		float guide_core=1.-smoothstep(.05,.84,abs(uv.y));
		float tile_core=1.-smoothstep(.04,.36,abs(abs(uv.y)-.39));
		float facets=mix(.78,.5+.26*flute+.27*prism,near_detail);
		float lens=pipe ? .13+.18*border+.79*guide_core : .148+border*(.51+.56*tile_core);
		float diffuser=mix(pipe?.65:.46,lens,close);
		float power=braking ? (pipe?1.8:3.93) : (lit?(pipe?1.02:.66):.0);
		base=vec3(.326,.007,.018)*facets*(.47+.44*diffuser);
		light=vec3(.172,.005,.013)*facets*diffuser*sky;
		light+=vec3(1.,.016,.023)*power*diffuser*facets;
		coat*=.43;
	}else if(part==4||part==5||part==8||part==10){
		float edge=part==8?abs((radial-.818)*5.6):max(abs(uv.x),abs(uv.y));
		float depth=1.-.72*smoothstep(.59,1.04,edge);
		float led=mix(.71,.42+.41*prism+.31*flute,near_detail);
		float band=.5+.5*cos(xy.y*2019.);
		if(part==5){
			float row=1.-smoothstep(.0,.3,abs(abs(uv.y)-.425));
			float vee=smoothstep(.61,.96,abs(uv.x));
			led*=mix(1.,.41+.99*row+.61*vee+.15*band,close);
		}
		float crystal=guide*(.54+.49*led)*mix(.83,depth,close);
		float power=part==5?(braking?4.48:(lit?.42:.024)):(braking?2.52:(lit?1.42:.059));
		if(part==10)power=braking?3.87:.0;
		base=vec3(.355,.006,.017)*crystal;
		light=ruby*power*crystal;
		light+=vec3(.154,.003,.006)*sky*crystal;
		coat*=.595;
	}else if(part==1||part==7||part==9){
		float edge=part==9?abs(radial-.887)*8.:max(abs(uv.y),abs(uv.x));
		float diffuser=1.-.56*smoothstep(.48,1.+uv_pixel*.66,edge);
		if(part==7){
			float tile=max(abs(uv.x),abs(uv.y));
			float bevel=1.-smoothstep(.0,.29,abs(tile-.69));
			diffuser*=mix(.8,.25+.87*bevel,close);
		}
		base=vec3(.31,.372,.458)*guide*diffuser;
		light=white*guide*mix(.79,diffuser,close)*(lit?1.64:.61);
	}else{
		// Original two-distance colour tags on patrols,
		// unwrapped high stop lights and the simplified street bodies.
		bool reverse_light=COLOR.b>.5;
		bool lamp=COLOR.g>.5;
		bool signal=flash&&x>.68;
		vec3 tint=imported_tail?ruby:white;
		float power=lit?1.84:.51;
		if(imported_tail){
			bool center=x<.186 && chassis.y>1.05;
			power=braking?3.55:(center?.008:(lit?1.31:.107));
		}else if(reverse_light){
			power=reversing?2.3:0.;
		}else if(lamp){
			power=lit?3.5:.034;
		}
		if(signal&&!reverse_light){tint=amber;power=2.9;}
		base=tint*(imported_tail?.37:.23)*guide;
		light=tint*power*guide;
		if(lamp&&!imported_tail&&!signal){
			float glass=.3+.7*smoothstep(-.24,.35,ray.y);
			base=vec3(.032,.053,.093)*glass;
			light+=vec3(.11,.19,.32)*glass*sky;
			coat*=2.;
		}
	}
	bool high_stop=part==10 || (part==0 && imported_tail && x<.186 && chassis.y>1.05);
	float watts=high_stop?1.:bulb_power(chassis);
	float cover=.74;
	if (watts<.9999 || crush_a.w>.18) {
		vec4 broken=broken_optic(chassis,watts,pixel);
		float cloud=clamp(.421*broken.x+.42*broken.z+broken.w,.0,1.);
		base=mix(base,vec3(.014,.017,.022),cloud);
		base+=vec3(.363,.413,.468)*broken.y;
		light=light*watts+vec3(.167,.211,.248)*broken.y*(.23+.77*sky);
		coat*=1.-.91*cloud;
		gloss=min(.816,gloss+.42*cloud);
		cover*=1.-cloud;
	}
	ALBEDO=base;
	EMISSION=light+coat;
	METALLIC=.22;
	CLEARCOAT=cover;
	CLEARCOAT_ROUGHNESS=.131;
	ROUGHNESS=gloss;
}
