shader_type spatial;
#include "res://scripts/palette.gdshaderinc"

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D signal_optics : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D sign_film : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
uniform bool night = false;
uniform bool wet = false;
varying vec3 world;
varying flat float channel;
varying flat float phase;
varying flat vec3 dye;
varying float shelter;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	dye = art_color(COLOR.rgb);
	channel = UV2.x;
	shelter = UV2.y;
	phase = INSTANCE_CUSTOM.r;
}

void fragment() {
	vec2 coord = vec2(world.x+world.z,world.y+0.37*world.x);
	float grit = texture(grain,coord*3.4).r;
	float patina = (grit-0.4)*0.33;
	float splash = 1.0-smoothstep(0.18,0.63,world.y);
	float wear=smoothstep(.385,.714,grit)*.20;
	ALBEDO = dye*(1.0+patina-0.37*splash)*(.619+.381*shelter);
	AO=shelter;
	ROUGHNESS = (wet ? 0.27 : 0.57)+patina;
	METALLIC = 0.30;
	if (channel > 0.5 && channel < 3.5) {
		vec2 p = UV*2.0-1.0;
		float r = length(p);
		float blur = clamp(fwidth(r),0.01,0.6);
		float disc = 1.0-smoothstep(.858-blur*.5,.858+blur*.5,r);
		float rim = (1.0-smoothstep(0.94,1.0,r))*smoothstep(0.87,0.92,r);
		vec2 cells = p*8.5;
		cells.x += mod(floor(cells.y),2.0)*0.5;
		float bead = 1.0-smoothstep(0.17,0.45,length(fract(cells)-0.5));
		float fine=1.-smoothstep(.014,.109,blur);
		bead = mix(.36,bead,fine);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		// One optical cup per diode. Mip the short ridges before they
		// turn into a moving grid, with the same aggregate output from afar.
		vec3 optic=texture(signal_optics,UV).rgb;
		float focused=.045+.89*smoothstep(.24,.925,optic.b);
		float catchlight=.139*max(.0,dot(optic.rg-.5,vec2(-.74,1.)));
		bead=mix(bead,focused+catchlight,fine);
		rim+=.65*fine*optic.b*(1.-disc);
#endif
		float on = 1.0-step(0.5,abs(channel-phase-1.0));
		float lens=clamp(1.-r*r,.0,1.);
		float fresnel=pow(clamp(1.-dot(NORMAL,VIEW),.0,1.),4.);
		float sky=smoothstep(.15,.82,p.y+fresnel);
		float ridges=.079*fine*sin(r*236.);
		vec3 glass=dye*(.058+.132*bead)*(.57+.43*lens);
		glass+=vec3(.044,.054,.07)*sky*(.54+fresnel+ridges);
		ALBEDO=mix(art_color(vec3(.093))+.109*rim,glass,disc);
		EMISSION=dye*on*disc*(.77+2.03*bead)*(.72+.28*lens+ridges);
		ROUGHNESS = .174+.26*rim;
		METALLIC = .114;
	} else if (channel > 3.5 && channel < 4.5) {
		ALBEDO=art_color(phase<.5?vec3(.495,.841,.64):vec3(.93,.497,.407));
		EMISSION=ALBEDO*(night?.35:.0);
		ROUGHNESS=.46;
		METALLIC=.06;
	} else if (channel > 4.5 && channel < 5.5) {
		float rings=sin(world.z*561.)*sin(world.x*557.);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 film=texture(sign_film,coord*2.63).rgb;
		float clear=1.-smoothstep(.005,.033,length(fwidth(coord)));
		rings=mix(rings,((film.b-.5)*2.+.45*(film.r-.5)-.51*film.g)*clear,.92);
#endif
		EMISSION = dye*(night ? 2.12 : .0);
		ALBEDO *= .741+rings*.135;
		ROUGHNESS=.3;
	} else if (channel<6.5 && channel>5.5) {
		// Dots on the unlit matrix stay behind the live labels.
		vec2 at=vec2((world.x+world.z)*.707107,world.y);
		float fine=1.-smoothstep(.001,.005,length(fwidth(at)));
		float cells=length(fract(at*155.)-.5);
		float window=pow(clamp(1.-dot(NORMAL,VIEW),.0,1.),4.);
		ALBEDO = ALBEDO*(.661+.86*fine*(1.-smoothstep(.17,.4,cells)))+.044*window;
		ROUGHNESS=.375;
		METALLIC=.055;
	} else if(channel>8.5) {
		ROUGHNESS=.871;
		METALLIC=.03;
	} else if(channel>7.5) {
		ALBEDO=mix(ALBEDO,vec3(.115,.108,.096),wear);
		METALLIC=.24;
	} else if(channel>6.5) {
		ROUGHNESS=(wet?.231:.379)+patina;
		METALLIC=.72;
	}
}
#include "res://scripts/cartoon_light.gdshaderinc"
