// Soft variations in dye sit beneath a fine diagonal twill. Filtering the
// stitching and the twill separately keeps distant clothing from shimmering.
uniform sampler2D fibre_color : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fibre_normal : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float fibre_balance = 0.45;
uniform float fibre_scale = 4.0;
uniform sampler2D weave : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D denim : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D denim_normal : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leather : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leather_normal : repeat_enable, filter_linear_mipmap_anisotropic;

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
		slope = texture(leather_normal,uv).rg*2.0-1.0;
	} else if (coat) {
		value = texture(fibre_color,uv).rgb;
		slope = texture(fibre_normal,uv).rg*2.0-1.0;
	} else {
		value = texture(denim,uv).rgb;
		slope = texture(denim_normal,uv).rg*2.0-1.0;
	}
	// Stagger pairs of twill yarns and add irregular warp slubs. Gate each
	// scale by its on-screen footprint to keep moving sleeves stable.
	vec2 cloth=vec2(rest.x+0.66*rest.z, rest.y-0.58*rest.z);
	float footprint=max(length(dFdx(cloth)),length(dFdy(cloth)));
	float weave_mask=1.0-smoothstep(0.00062,0.0024,footprint);
	float slub_mask=1.0-smoothstep(0.002,0.009,footprint);
	if (!hide && slub_mask>0.0) {
		vec2 yarn=cloth*vec2(2170.0,1730.0);
		float slub=texture(weave,cloth*vec2(1.3,6.4)).r-0.50;
		float phase=yarn.x-yarn.y*0.68+2.4*slub;
		float ridge=sin(phase)*weave_mask;
		slope+=vec2(0.18,-0.122)*ridge+vec2(0.0,slub*0.31*slub_mask);
		value+=vec3(0.089*slub*slub_mask+0.024*cos(phase)*weave_mask);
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
	// Nested cotton loops on the fine yarn. Fade them before one thread
	// would span fewer than two pixels during movement.
	float loops=1.-smoothstep(.00034,.00072,footprint);
	vec2 ply=warp*vec2(5088.,4224.);
	float nap=cos(ply.x+1.13*grain+.77*sin(ply.y))*sin(ply.y+.68*grain);
	stitch+=.63*nap*loops;
	return vec3(dye*0.24+wide*grain*0.35+fine*stitch*0.14,grain*wide,stitch*fine);
}

float stitch_line(float across, float run) {
	float thickness = clamp(fwidth(across),0.0004,0.008);
	float fibre = 1.0-smoothstep(0.0004,0.0013+thickness,abs(across));
	float ends = smoothstep(0.1,0.4,cos(733.0*run));
	return fibre*ends*(1.0-smoothstep(0.002,0.006,fwidth(run)));
}
