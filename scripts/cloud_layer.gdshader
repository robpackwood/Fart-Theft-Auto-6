shader_type sky;

// Keep the cloud domes fixed in world space and move the direct light.
// The globals animate the sky between environment updates without a
// per-frame change to a sky material parameter (and a new HDR convolution).
global uniform vec4 gas_air;
global uniform vec4 gas_front;
global uniform vec4 gas_strike;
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

float stars(vec2 st) {
	vec3 a = fract(floor(st).xyx*vec3(0.1031,0.103,0.0973));
	a += dot(a,a.yzx+19.19);
	float rnd = fract((a.x+a.y)*a.z);
	return (1.0-smoothstep(0.0,0.16,length(fract(st)-0.5)))*smoothstep(0.93,1.0,rnd);
}

float spark(float i) {
	return fract(sin((i+gas_strike.z)*47.151)*169.423);
}
float step_noise(float n) {
	return mix(spark(floor(n)),spark(1.+floor(n)),fract(n));
}
float fork(float y) {
	return dot(vec4(.122,.043,.022,.012),vec4(step_noise(6.4*y),step_noise(18.2*y),step_noise(47.*y),step_noise(112.*y))-.5);
}
vec3 strike(vec3 d) {
	vec2 axis=gas_strike.xy;
	float ahead=dot(d.xz,axis);
	float y=d.y/max(.38,ahead);
	float s=dot(d.xz,vec2(-axis.y,axis.x))/max(.38,ahead);
	vec3 cloud=vec3(.135,.225,.446)*(.45+1.86*pow(max(.0,dot(normalize(vec3(axis.x,.52,axis.y)),d)),8.));
	if (ahead>.535 && abs(s)<.414 && y<.941 && y>.013) {
		float arc=fork(y);
		float dist=abs(s-arc);
		float fade=1.-smoothstep(gas_strike.w-.136,gas_strike.w,y);
		float hot=.84*exp(-dist*65.)+1.57*(1.-smoothstep(.00065,.0028,dist));
		for (int i=0;i<4;i++) {
			float t=.173+.134*float(i);
			float dy=t-y;
			if(dy>0. && dy<.235) {
				float offset=fork(t)+(mod(float(i),2.)-.5)*dy*1.41+(arc-fork(t))*.676;
				float branch=abs(s-offset);
				hot+=(1.-smoothstep(.0002,.0018,branch))*(1.-smoothstep(0.,.199,dy));
			}
		}
		cloud+=vec3(.77,.862,1.)*hot*fade;
	}
	return cloud;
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
	if(cover < .999) {
		float shelter = smoothstep(.086,.57,sun_distance);
		vec3 p = normalize(d + vec3(sin(gas_air.x*1.24)*.379,0.,sin(gas_air.y*1.21)*.327)*height*shelter);
		float a = atan(dot(p.xz,vec2(-bearing.y,bearing.x)),dot(p.xz,bearing)+.000001);
		float e = asin(clamp(p.y,0.,1.));
		vec2 uv=vec2(.595+a/TAU,.5-atan(2.172*sin(e),cos(e))/PI);
		vec3 raw = wet ? textureLod(other_plate,uv,blur).rgb : textureLod(plate,uv,blur).rgb;
		// Clip the captured disc before adding the time-dependent key.
		vec3 scene = min(raw*vec3(1.41,1.52,1.66),vec3(5.8));
		clear_sky=scene*(1.+scene*.072)/(scene+.62);
		{
			float air=smoothstep(.01,.205,clear_sky.b-clear_sky.r);
			clear_sky*=mix(vec3(1.),vec3(.53,.91,1.24),air);
			vec3 blue=mix(vec3(.57,.795,1.01),vec3(.015,.152,.535),pow(height,.445));
			clear_sky=mix(clear_sky,blue,pale);
			clear_sky*=vec3(1.+warmth*.144,1.,1.-warmth*.141);
		}
		if(amber>.0) {
			vec3 evening=min(textureLod(dusk_plate,vec2(.6038+a/TAU,.5-e/PI),blur).rgb*vec3(.63,.52,.51),vec3(4.));
			evening=evening*(1.+evening*.072)/(evening+.62);
			evening*=mix(vec3(.62,.75,1.17),vec3(1.3,1.08,.94),smoothstep(-.37,.9,dot(d,solar)));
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
		veil*=mix(vec3(1.),mix(vec3(1.46,.81,.65),vec3(.66,.68,.95),smoothstep(.0,.62,height)),amber);
		// Let a bank of thickening cloud cover only parts of the sunlit plate.
		float optical=clamp(.53-dot(veil,vec3(.21,.72,.07)),-.43,.41);
		rain_cover=clamp(cover+4.*cover*(1.-cover)*optical,0.,1.);
	}
	vec3 sky_rgb=mix(clear_sky,veil,rain_cover);
	if (darkness > 0.) {
		vec3 daylight = sky_rgb;
		// The daytime HDR plate contains a solar disc many stops above
		// white. Squaring that radiance in the night cloud pass creates a
		// second sun in the filtered sky reflections. Compress only the
		// highlights, keeping the cloud contrast and the actual moon.
		float energy=max(0.,dot(sky_rgb,vec3(0.21,0.72,0.07)));
		float high=max(0.,energy-.78);
		float clouds=min(.78,energy)+.29*(1.-exp(-high*3.44828));
		sky_rgb = vec3(.0026,.006,.021)+vec3(.047,.068,.105)*clouds*clouds;
		// City glow caught under low cloud, with dark gaps out at sea.
		float pool = pow(.5+.39*cos(azimuth*3.0)+.11*cos(azimuth*7.),2.);
		float lower = exp(-max(0.,d.y)*9.2)*(.32+.68*clouds);
		sky_rgb += mix(vec3(.017,.022,.045),vec3(.122,.063,.043),pool)*lower;
		if (cover<.997) {
			sky_rgb += (1.-cover)*vec3(0.30,0.47,0.69)*(1.-smoothstep(.38,.88,clouds))*stars(vec2(azimuth,asin(d.y))*122.0)*smoothstep(0.02,0.36,d.y);
			float moon = sun_distance;
			sky_rgb += (1.-cover)*vec3(0.69,0.81,1.0)*(0.25*exp(-moon*9.0)+1.0-smoothstep(0.020,0.022,moon));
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
	if (gas_air.w>.001) sky_rgb+=gas_air.w*strike(d)*(.35+1.25*min(.88,dot(veil,vec3(.27,.55,.18))));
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
