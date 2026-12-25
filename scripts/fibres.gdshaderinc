// One flannel pattern in metres for the walking rig and the seated cut.
vec3 flannel_dye(vec3 cloth,vec3 ink,vec3 ivory,vec2 warp,float pitch,float phase_offset,float close_detail) {
	float check_x=cos(warp.x*pitch+phase_offset);
	float check_y=cos(warp.y*pitch);
	float grid=.5+.5*max(check_x,check_y);
	float crossing = smoothstep(-.34,.19,check_x)+smoothstep(-.34,.19,check_y);
	float thread = smoothstep(.977,.999,grid);
	float inner = smoothstep(.73,.97,check_x*(4.*check_x*check_x-3.));
	cloth=mix(cloth,ink,clamp(crossing*.363,.0,.87)*close_detail+.23*(1.-close_detail));
	return mix(cloth,ivory,close_detail*(.23*thread+.066*inner));
}

// Soft variations in dye sit beneath a fine diagonal twill. Filtering the
// stitching and the twill separately keeps distant clothing from shimmering.
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D top_thread : repeat_enable, filter_linear_mipmap;
uniform sampler2D sole_relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D slub : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D indigo_grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nappa : repeat_enable, filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D fibre_color : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fibre_normal : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float fibre_balance = 0.45;
uniform float fibre_scale = 4.0;
#ifdef STREET_PATTERNS
// Sleeve, knee and waistband. RG slope, B relief and A ink wear.
uniform sampler2DArray fold_field : repeat_enable, filter_linear_mipmap_anisotropic;
#else
// Cycles swatch. R encodes folded relief, G distressed ink, B twill wear.
uniform sampler2D rumple : repeat_enable, filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D weave : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D denim : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D denim_normal : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leather : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leather_normal : repeat_enable, filter_linear_mipmap_anisotropic;

#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
global uniform vec4 gas_sun;
#include "res://scripts/street_reflection.gdshaderinc"
// Keep the skin and cloth on the same side of the light as the portrait.
// Lit fibres take on the colour of the sky while bare arms transmit warmth.
vec3 street_bounce(vec3 cloth,vec3 n,vec3 view,mat3 camera,float skin,float damp) {
	float key=max(.0,dot(n,camera*normalize(vec3(-.66,.71,.34))));
	float warm=max(.0,dot(n,camera*normalize(vec3(.74,.39,.59))));
	float sky=max(.0,dot(n,camera[1])+.29);
	float fuzz=pow(1.-clamp(abs(dot(n,view)),.0,1.),3.);
	float sun=clamp(gas_sun.w,.0,1.);
	float back=max(.0,-dot(camera*gas_sun.xyz,view));
	vec3 fill=cloth*(vec3(1.,.945,.893)*(.37*key+.069*sky)+vec3(1.,.74,.555)*.24*warm);
	vec3 edge=vec3(.83,.88,1.)*.027*sky*(1.-.76*damp)+vec3(1.,.571,.287)*.077*back;
	vec3 ambient=street_reflection(n,view,camera,sun,damp)*(.37+.24*skin);
	return ambient+(fill+edge*fuzz*(1.-.29*skin))*(.26+.74*sun);
}
#endif

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
// Reuse the registered leather and denim photos on 16-unit devices.
// Mip both offset taps like the centre, including on moving sleeves.
vec2 clothing_relief(sampler2D swatch,vec2 uv,vec3 centre) {
	vec2 step_uv=1./vec2(textureSize(swatch,0));
	vec2 next=vec2(texture(swatch,uv+vec2(step_uv.x,.0)).g,
		texture(swatch,uv+vec2(.0,step_uv.y)).g);
	return clamp((centre.g-next)*1.91,vec2(-.41),vec2(.41));
}
#endif

// Read the photographs as scalar data in both colour pipelines. Derive a
// tangent frame in view space after skinning, since the rest pose and the
// posed limbs can point in very different directions.
float dress_surface(vec3 rest, vec3 point, inout vec3 normal, bool hide, bool coat) {
	vec2 uv = vec2(rest.x+0.66*rest.z, rest.y-0.58*rest.z);
	uv *= hide ? 2.5 : (coat ? fibre_scale : 5.3);
	vec3 value;
	vec2 slope;
	if (hide) {
		value = texture(leather,uv).rgb;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		slope=clothing_relief(leather,uv,value);
#else
		slope = texture(leather_normal,uv).rg*2.0-1.0;
#endif
	} else if (coat) {
		value = texture(fibre_color,uv).rgb;
		slope = texture(fibre_normal,uv).rg*2.0-1.0;
	} else {
		// The scan includes two sewn edges. Replace those bands with
		// adjacent twill so the model's own seams define the pattern.
		float x=fract(uv.x);
		float strip=1.-smoothstep(.034,.069,min(abs(x-.412),abs(x-.931)));
		vec2 lift=uv+vec2(.216,-.057);
		vec3 grain=texture(denim,uv).rgb;
		vec3 clear=texture(denim,lift).rgb;
		value=mix(grain,clear,strip);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		slope=mix(clothing_relief(denim,uv,grain),clothing_relief(denim,lift,clear),strip);
#else
		slope = mix(texture(denim_normal,uv).rg,texture(denim_normal,lift).rg,strip)*2.0-1.0;
#endif
	}
	// Stagger pairs of twill yarns and add irregular warp slubs. Gate each
	// scale by its on-screen footprint to keep moving sleeves stable.
	vec2 cloth=vec2(rest.x+0.66*rest.z, rest.y-0.58*rest.z);
	float footprint=max(length(dFdx(cloth)),length(dFdy(cloth)));
	float weave_mask=1.0-smoothstep(0.00062,0.0024,footprint);
	float slub_mask=1.0-smoothstep(0.002,0.009,footprint);
	#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// The grain follows the unposed panel on every actor, including the
	// driver. Keep the larger changes in dye after the threads fade out.
	if(slub_mask>0.){
		vec2 base=cloth*vec2(5.7,5.1);
		if(hide){
			vec3 grain=texture(nappa,base*.72).rgb-vec3(.686,.504,.192);
			slope+=vec2(grain.x*.32,-.21*grain.z)*weave_mask;
			value+=(.061*grain.y-.038*grain.z+.042*grain.x)*slub_mask;
		}else if(!coat){
			vec3 twill=texture(indigo_grain,base*1.48).rgb-vec3(.5,.147,.504);
			slope+=vec2(.346,-.231)*twill.r*weave_mask;
			value+=vec3(.136*twill.b+.164*twill.g)*slub_mask;
		}else{
			vec3 loops=texture(slub,base).rgb-vec3(.5,.057,.5);
			slope+=loops.rg*vec2(.24,.33)*weave_mask;
			value+=(.125*loops.b+.14*loops.g)*slub_mask;
		}
	}
#endif
	if (!hide && slub_mask>0.0) {
		// Loop direction follows the unposed panel. Dye has the widest
		// footprint. The fine nap disappears before the knit itself.
		vec2 grain=cloth;
		vec3 yarn=texture(weave,grain*6.25).rgb-.5;
		float nap=yarn.b*weave_mask;
		float raised=yarn.g*weave_mask;
		slope+=vec2(raised*.41+nap*.28,yarn.r*.25*slub_mask-nap*.31);
		value+=vec3(.117*yarn.r*slub_mask+.072*raised+.05*nap);
	}
	vec2 du = dFdx(uv);
	vec2 dv = dFdy(uv);
	vec3 u = cross(dFdy(point), normal);
	vec3 v = cross(normal, dFdx(point));
	vec3 s = u*du.x + v*dv.x;
	vec3 t = u*du.y + v*dv.y;
	float size = max(dot(s,s),dot(t,t));
	normal = normalize(normal + (s*slope.x + t*slope.y)*inversesqrt(max(size,0.00000000001)) * 0.78);
	float tint = dot(value, vec3(0.33333));
	return clamp((tint - (hide ? 0.186 : (coat ? fibre_balance : 0.422))) * (hide ? 3.7 : 1.48), -0.43, 0.42);
}

// The radial coordinates rotate with each sweep, so strands follow a
// lock all the way around bends. Fade the finer bands independently.
float hair_fibres(vec2 radial, vec3 p, float grain) {
	float phase = atan(radial.x, radial.y + 0.00001) + 0.18 * sin(p.y*35.0 + p.x*16.0 + p.z*28.0);
	float pixel = fwidth(phase);
	float curl = cos(phase*10.0 + grain*3.2) * (1.0-smoothstep(0.1,0.37,pixel));
	float strand = sin(phase*38.0 + 6.0*grain) * (1.0-smoothstep(0.024,0.096,pixel));
	return 0.97 + curl*0.115 + strand*0.19 + grain*0.32;
}
vec3 textile(vec3 p) {
	vec2 cloth = vec2(p.x+0.71*p.z,p.y-0.23*p.z);
	vec2 warp = vec2(cloth.x*0.97+cloth.y*0.26,cloth.y*0.97-cloth.x*0.26);
	float footprint = max(length(dFdx(cloth)),length(dFdy(cloth)));
	float fine = 1.0-smoothstep(0.0013,0.0051,footprint);
	float wide = 1.0-smoothstep(0.007,0.025,footprint);
	float grain = texture(weave,cloth*2.7).r-0.50;
	float dye = texture(weave,cloth*vec2(0.48,0.26)).r-0.50;
	float yarn = cos(1590.0*warp.x)*cos(1320.0*warp.y);
	float rib = sin(694.0*(warp.x+warp.y)+1.12*grain);
	float stitch = 0.68*yarn+0.32*rib;
	// Correlate broad variations in dye to the underlying fabric.
	vec3 spun=texture(weave,warp*3.125).rgb-.5;
	grain+=.47*spun.r;
	stitch+=.83*spun.g+.55*spun.b;
	return vec3(dye*0.24+wide*grain*0.35+fine*stitch*0.14,grain*wide,stitch*fine);
}

float stitch_line(float across, float run) {
	float thickness = clamp(fwidth(across),0.0004,0.008);
	float fibre = 1.0-smoothstep(0.0004,0.0013+thickness,abs(across));
	float progress=fwidth(run);
	float ends = smoothstep(0.1,0.4,cos(733.0*run));
	float coverage=fibre*ends;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	// Four 4.3 mm stitches run down each repeat. Sample the twisted
	// fibres only in the narrow strip where the needle enters the seam.
	float resolution=max(progress,thickness);
	if(abs(across)<.0027 && resolution<.0025){
		vec2 uv=vec2(run/.0172,.5+across/.011);
		vec3 strand=textureLod(top_thread,uv,log2(resolution*33400.)).rgb;
		float raised=smoothstep(.047,.694,strand.b);
		raised*=.88+.46*(strand.g-.5)-.24*(strand.r-.5);
		coverage=mix(coverage,raised,1.-smoothstep(.00053,.0025,resolution));
	}
#endif
	return coverage*(1.0-smoothstep(0.002,0.006,progress));
}
