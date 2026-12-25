shader_type sky;

// Keep the cloud domes fixed in world space and move the direct light.
// The globals animate the sky between environment updates without a
// per-frame change to a sky material parameter (and a new HDR convolution).
#define CLOUD_DOME
#include "res://scripts/storm.gdshaderinc"
global uniform vec4 gas_front;
global uniform vec3 gas_horizon;
global uniform float gas_twilight;
uniform sampler2D other_plate : filter_linear_mipmap, repeat_enable;
uniform sampler2D plate : filter_linear_mipmap, repeat_enable;
global uniform vec4 gas_sun;
uniform sampler2D dusk_plate : filter_linear_mipmap, repeat_enable;
uniform vec4 horizon : source_color;
uniform bool wet = false;
uniform bool night = false;
uniform bool sunset = false;

float stars(vec3 d) {
	// Stereographic coordinates avoid a seam or a pinched pole. Jitter
	// the stars inside their cells and integrate points below pixel size.
	vec2 st=d.xz*(182./(1.+max(d.y,.0)));
	vec3 a=fract(floor(st).xyx*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+19.19);
	vec3 rnd=fract((a.xxy+a.yzz)*a.zyx);
	vec2 delta=fract(st)-.5+(rnd.xy-.5)*.55;
	float size=mix(.039,.096,smoothstep(.990,1.,rnd.z));
	float pixel=min(.2,.44*length(fwidth(st)));
	float width=size*size+pixel*pixel;
	return exp(-dot(delta,delta)/width)*(size*size/width)*smoothstep(.926,1.,rnd.z);
}

float lunar_disc(vec3 ray,vec3 light,float distance_to_moon) {
	// A lit sphere with a soft terminator. Use the same direction
	// as the moonlight on the street and the sea.
	vec3 tangent=normalize(vec3(light.z,0.,-light.x)+vec3(.0001,.0,.0));
	vec2 q=vec2(dot(ray,tangent),dot(ray,cross(light,tangent)))/.021;
	float z=sqrt(max(.0,1.-dot(q,q)));
	float phase=max(.0,.76*z+.59*q.x+.27*q.y);
	float aa=max(.00079,fwidth(distance_to_moon)*.61);
	return (1.-smoothstep(.021-aa,.021+aa,distance_to_moon))*(.084+1.04*sqrt(phase));
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 solar = gas_sun.xyz;
	vec2 bearing = vec2(-.309017,-.951057);
	float amber = night ? 0. : 1.-smoothstep(.3584,.6293,solar.y);
	float azimuth = atan(dot(d.xz, vec2(-bearing.y,bearing.x)),dot(d.xz,bearing)+0.000001);
	float height = max(0.,d.y);
	float sun_distance = length(d-solar);
	float pale = clamp(-gas_front.x,0.,1.);
	float cover = clamp(gas_front.x,0.,1.);
	float haze = gas_front.z;
	float darkness = night ? 1. : gas_twilight;
	float warmth = gas_front.w * (1.-darkness);
	float blur = AT_CUBEMAP_PASS ? 2.3 : .32;
	vec3 clear_sky = vec3(0.);
	float rain_cover = cover;
	float silver=.0;
	if(cover < .999) {
		float shelter = smoothstep(.086,.57,sun_distance);
		vec3 p = normalize(d + vec3(sin(gas_air.x*1.24)*.379,0.,sin(gas_air.y*1.21)*.327)*height*shelter);
		float a = atan(dot(p.xz,vec2(-bearing.y,bearing.x)),dot(p.xz,bearing)+.000001);
		float e = asin(clamp(p.y,0.,1.));
		vec2 uv=vec2(.595+a/TAU,.5-atan(2.172*sin(e),cos(e))/PI);
		vec3 raw = wet ? textureLod(other_plate,uv,blur).rgb : textureLod(plate,uv,blur).rgb;
		// Separate the relatively neutral cloud from blue air. This also
		// limits the old solar hotspot in the HDR panorama. Keep it in wind
		// space while the sun and its forward scattering follow the clock.
		float mist=1.-smoothstep(.035,.36,p.y);
		vec2 old_disc=(uv-vec2(.595,.234))*vec2(13.,11.);
		float flare=exp(-dot(old_disc,old_disc));
		float whiteness=raw.r/(raw.b+.008);
		float cloud=smoothstep(.291+.28*mist+.254*flare,.795+.095*mist+.09*flare,whiteness);
		cloud*=1.-pale*mix(.749,1.,smoothstep(.094,.47,height));
		float luma=dot(raw,vec3(.26,.65,.09));
		float lit=(1.-.37*flare)*luma/(luma+.58+.798*flare);
		silver=cloud*(.19+lit*.81);
		float toward=clamp(.5+.5*dot(d,solar),.0,1.);
		float scatter=toward*toward*toward*toward;
		vec3 blue=mix(vec3(.555,.731,.963),vec3(.008,.083,.377),pow(height,.307));
		blue+=vec3(.047,.144,.193)*scatter;
		// A cool base in shade and a warm shoulder on the lit edge.
		vec3 cotton=mix(vec3(.133,.222,.373),vec3(1.124,1.135,1.133),lit);
		cotton+=.075*scatter;
		clear_sky=mix(blue,cotton,cloud);
		clear_sky*=vec3(1.+warmth*.144,1.,1.-warmth*.141);
		if(amber>.0) {
			// Read the broad dusk colour relative to the moving key. Keep
			// cloud detail on the same plate as in daylight through the fade.
			float around=atan(dot(d.xz,vec2(-solar.z,solar.x)),dot(d.xz,solar.xz)+.000001);
			vec2 dusk_uv=vec2(.61+around/TAU,.5-asin(clamp(height,.0,1.))/PI);
			vec3 glow=textureLod(dusk_plate,dusk_uv,4.8).rgb;
			vec3 evening=glow*vec3(.222,.196,.282);
			evening=evening/(evening+.687);
			evening*=mix(vec3(.525,.747,1.26),vec3(1.174,.811,.558),scatter);
			float gilded=smoothstep(.252,.903,lit);
			vec3 bank=mix(vec3(.134,.10,.191),vec3(.664,.403,.521),gilded);
			vec3 glow_rim=mix(vec3(.34,.134,.155),vec3(1.41,.762,.278),gilded);
			bank=mix(bank,glow_rim,scatter);
			// A thinner edge transmits more light towards the sunset.
			bank+=vec3(.468,.19,.061)*scatter*(1.-cloud);
			float rim=smoothstep(.48,.93,lit)*exp(-sun_distance*2.85);
			bank+=vec3(.52,.356,.133)*rim;
			evening=mix(evening,bank,cloud*.92);
			float dust=exp(-height*5.)*(.31+.69*toward);
			evening=mix(evening,vec3(1.045,.531,.382),dust*.56);
			clear_sky=mix(clear_sky,evening,amber);
		}
	}
	vec3 veil=vec3(0.);
	if(cover>.001) {
		vec3 p=normalize(d + vec3(sin(gas_air.x*1.418+.25),0.,sin(gas_air.y*1.774))*.687*height);
		float a=atan(dot(p.xz,vec2(-bearing.y,bearing.x)),dot(p.xz,bearing)+.000001);
		vec2 uv=vec2(.4668+a/TAU,.5-asin(clamp(p.y,0.,1.))/PI);
		vec3 raw = wet ? textureLod(plate,uv,blur).rgb : textureLod(other_plate,uv,blur).rgb;
		vec3 scene=raw*mix(vec3(.345,.367,.404),vec3(.174,.196,.237),gas_front.y);
		veil=scene*(1.+scene*.072)/(scene+.62);
		veil*=mix(vec3(1.),mix(vec3(1.46,.81,.65),vec3(.66,.68,.95),smoothstep(.0,.62,height)),amber*(1.-darkness));
		// Let a bank of thickening cloud cover only parts of the sunlit plate.
		float optical=clamp(.53-dot(veil,vec3(.21,.72,.07)),-.43,.41);
		rain_cover=clamp(cover+4.*cover*(1.-cover)*optical,0.,1.);
	}
	vec3 sky_rgb=mix(clear_sky,veil,rain_cover);
	if (darkness > 0.) {
		vec3 daylight = sky_rgb;
		// Keep the moonlit field independent of the sunset palette. At
		// the clock handoff the same cloud banks cross both skies.
		float rain_light=dot(veil,vec3(.21,.72,.07));
		float clouds=mix(.129+.86*silver,clamp(rain_light,.0,.96),rain_cover);
		sky_rgb=mix(vec3(.012,.024,.063),vec3(.0019,.004,.015),smoothstep(.03,.74,height));
		sky_rgb+=vec3(.037,.061,.113)*clouds*clouds;
		// City glow caught under low cloud, with dark gaps out at sea.
		float pool=pow(max(.0,.5+.39*cos(azimuth*3.)+.11*cos(azimuth*7.)),2.);
		float lower=exp(-height*6.7)*(.37+.92*clouds);
		sky_rgb+=mix(vec3(.018,.023,.046),vec3(.161,.066,.049),pool)*lower;
		if(cover<.997) {
			float clear=(1.-cover)*(1.-smoothstep(.16,.62,clouds));
			if(!AT_CUBEMAP_PASS)sky_rgb+=vec3(.32,.456,.716)*clear*stars(d)*smoothstep(.049,.38,height);
			float moon=lunar_disc(d,solar,sun_distance);
			float halo=.21*exp(-sun_distance*9.);
			sky_rgb+=(1.-cover)*vec3(.69,.81,1.)*(halo+moon*(1.-.42*clouds));
		}
		sky_rgb = mix(daylight,sky_rgb,darkness);
	}
	if (cover<.997 && darkness<1.) {
		vec3 sun_color = mix(vec3(1.0,0.91,0.74),vec3(1.0,0.44,0.16),amber);
		sun_color*=(1.-darkness)*(1.-smoothstep(.273,.918,cover));
		sun_color*=mix(vec3(1.),vec3(1.53,1.086,.774),warmth);
		sky_rgb += sun_color*(0.28*exp(-sun_distance*6.0)+0.48*exp(-sun_distance*28.0));
		sky_rgb += sun_color*(1.0-smoothstep(0.011,0.014,sun_distance))*2.2;
	}
	// The primary bow is centred on the antisolar point. It only appears
	// in the rainy sector with sunlight behind the viewer.
	if(warmth>.1 && gas_front.y>.02) {
		float width=(dot(-solar,d)-.751)*96.;
		vec3 band=exp(-pow(abs(vec3(width+.747,width,width-.924)),vec3(2.)));
		float intensity=warmth*gas_front.y*smoothstep(.0,.111,height);
		sky_rgb+=band*vec3(.53,.487,.471)*intensity;
	}
	vec3 fog=mix(mix(vec3(.542,.647,.716),vec3(.738,.432,.373),amber),vec3(.063,.074,.119),darkness);
	sky_rgb=mix(sky_rgb,fog,haze*(.534+.466*exp(-height*4.)));
	if (gas_air.w>.001) sky_rgb+=gas_air.w*strike(d,.0)*(.35+1.25*min(.88,dot(veil,vec3(.27,.55,.18))));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	sky_rgb = pow(max(sky_rgb,vec3(0.0)),vec3(0.45455));
#endif
	vec3 ground = mix(vec3(0.17,0.175,0.19),vec3(0.016,0.024,0.065),darkness);
	vec3 low=gas_horizon;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	low=pow(low,vec3(2.2));
#endif
	vec3 haze_line = mix(ground,low,smoothstep(-0.19,0.0,d.y));
	COLOR = mix(haze_line,sky_rgb,smoothstep(-0.009,mix(.084,.148,darkness),d.y));
}
