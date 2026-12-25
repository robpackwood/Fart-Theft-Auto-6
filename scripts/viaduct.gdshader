shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/stone_finish.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"

global uniform vec4 gas_sun;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D rail_mill : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D timber_preserve : repeat_enable,filter_linear_mipmap_anisotropic;
#endif
uniform sampler2D ballast:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D walnut:repeat_enable,filter_linear_mipmap_anisotropic;
uniform bool wet;
varying vec3 p;
varying vec3 axis;
varying float exposure;
varying flat float part;
varying flat vec2 paint_seed;
varying flat float powered;
varying flat float timber_batch;
varying float settle;

// A 23 m bay contains 36 sleepers. Integrate the rectangular footprint
// at both ends of the pixel instead of sampling one repeating edge.
float wood_area(float x){
	return floor(x)*.37+clamp(fract(x)-.315,.0,.37);
}

float collapse(vec3 ray,vec3 along,float pixel_height,float ortho){
	float d=max(.02,length(ray));
	float projected=length(cross(ray/d,along));
	float period=(23./36.)*projected*pixel_height/d;
	if(ortho>.5)period=(23./36.)*pixel_height;
	// Even the nearest end of a five-bay batch is over 116 m
	// away at retirement. Finish the handoff before then.
	float range_weight=smoothstep(58.,107.,d);
	float grazing=(1.-smoothstep(3.9,11.,period))*smoothstep(8.,22.,d);
	return max(range_weight,grazing);
}

void vertex(){
	p=VERTEX;
	axis=NORMAL;
	exposure=UV.y;
	part=UV.x;
	timber_batch=1.-step(.04,abs(COLOR.a-.25));
	settle=.0;
	if(timber_batch>.5){
		settle=collapse((MODELVIEW_MATRIX*vec4(p,1.)).xyz,normalize(MODELVIEW_MATRIX[2].xyz),
			.5*VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1][1]),PROJECTION_MATRIX[3][3]);
		VERTEX.y=mix(p.y,min(p.y,-1.212),settle);
	}
	vec3 root=MODEL_MATRIX[3].xyz;
	vec2 bay=floor(root.xz/23.+.5);
	paint_seed=fract(vec2(dot(bay,vec2(.338,.714)),dot(bay,vec2(.853,.369)))+.331);
	powered=city_supply(root);
	COLOR.rgb=art_color(COLOR.rgb);
}

void fragment(){
	vec3 n=abs(axis);
	vec2 plane=n.y>max(n.x,n.z)?p.xz:vec2(n.x>n.z?p.z:p.x,p.y);
	vec2 dx=dFdx(plane),dy=dFdy(plane);
	vec3 ds=dFdx(p),dt=dFdy(p);
	// Local Z follows both lines, including the rotated viaduct. As the
	// ties merge at a grazing angle, integrate the wood and gravel together.
	float tie_cycles=(abs(ds.z)+abs(dt.z))*(36./23.);
	float unresolved=smoothstep(.24,.85,tie_cycles);
	float pixel=max(length(ds),length(dt));
	float near=1.-smoothstep(.009,.05,pixel);
	float medium=1.-smoothstep(.045,.152,pixel);
	float rain=wet?.39+.61*max(.0,axis.y):.0;
	float night=1.-smoothstep(.05,.48,gas_sun.w);
	float foot=smoothstep(.001,.031,p.y)*(1.-smoothstep(.23,1.374,p.y));
	float occlusion=exposure;
	vec3 hue=COLOR.rgb;
	vec3 lamp=vec3(.0);
	float relief=.0;
	float gloss=.49;
	float metal=.0;
	if(part<1.5){
		bool raw=part>.5;
		metal=raw?.665:.294;
		gloss=raw?.376:.48;
		// Rust below the cap angles, with wet streaks on vertical steel.
		vec2 co=plane+paint_seed;
		if(medium>.0){
			vec2 scale=vec2(.82,.196);
			vec3 leak=textureGrad(runoff_map,plane*scale+paint_seed,dx*scale,dy*scale).rgb;
			float runoff=leak.r*(.38+leak.g)*medium;
			float loss=clamp(.56*runoff+.61*foot+.24*paint_seed.y,.0,1.);
			hue=metal_finish(hue,co,.467+loss,metal,medium,gloss);
			hue=mix(hue,art_color(vec3(.432,.254,.157)),loss*.42*medium);
			hue*=1.-.21*runoff;
			relief=.00073*leak.b;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
			vec3 mill=textureGrad(rail_mill,co*.84,dx*.84,dy*.84).rgb;
			float rust=mill.b*near*(.157+.843*loss);
			hue=mix(hue,art_color(vec3(.472,.251,.127)),rust*.651);
			gloss+=.19*rust+.071*(mill.g-.51)*near;
			relief+=.00076*(mill.g-mill.r);
#endif
		}
		// The wheel polishes the narrow running face along local Z.
		if(raw && p.y>=-.964 && p.y<=-.952 && abs(abs(p.x)-.726)<.05){
			float polish=1.-smoothstep(.017,.088,abs(ds.x)+abs(dt.x));
			gloss=mix(gloss,.213-.055*rain,polish);
			metal=mix(metal,.79,polish);
			hue+=vec3(.074*polish);
		}
	}else if(part<2.5){
		gloss=.746;
		hue=stone_finish(hue,plane,dx,dy,paint_seed,.79,.64,.77,rain,.17,relief,gloss);
		hue*=1.-.31*foot;
	}else if(part<3.5){
		float stripe=abs(fract((p.y+sign(axis.z)*p.x*.682)*3.21)-.5);
		float aa=clamp(pixel*2.71,.003,.249);
		float dark=mix(.5,smoothstep(.25-aa,.25+aa,stripe),medium);
		hue=mix(hue,art_color(vec3(.096,.108,.134)),dark);
		float wear=textureGrad(powder_coat,2.*plane+paint_seed,2.*dx,2.*dy).r;
		hue=mix(hue,art_color(vec3(.518,.457,.338)),wear*near*.8);
		gloss=.35;
		float face=clamp(dot(VIEW,NORMAL),.0,1.);
		lamp=hue*(.084+.51*night)*(.324+.676*face*face);
	}else if(part<4.5){
		float prism=cos(p.z*377.)*cos(p.y*377.);
		lamp=hue*(.66+night*1.449)*(.93+.14*(1.-smoothstep(.003,.008,pixel))*prism)*powered;
		gloss=.21;
	}else if(part<5.5){
		// Creosote-treated ties. Vary the grain from tie to tie.
		vec2 dir=vec2(p.x,n.y>n.z?p.z:p.y);
		vec2 uv=dir*vec2(.433,1.915)+paint_seed+vec2(floor(p.z*(36./23.))*.697,.0);
		// The random offset between timbers is not part of the grain scale.
		vec2 scale=vec2(.433,1.915);
		vec3 timber=textureGrad(walnut,uv,(n.y>n.z?ds.xz:ds.xy)*scale,(n.y>n.z?dt.xz:dt.xy)*scale).rgb;
		hue*=.642+.84*timber.r-.254*timber.g;
		hue*=.72+.28*smoothstep(.09,.248,abs(abs(p.x)-.726));
		relief=.0021*(timber.r-timber.g);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 tar=textureGrad(timber_preserve,uv,(n.y>n.z?ds.xz:ds.xy)*scale,(n.y>n.z?dt.xz:dt.xy)*scale).rgb;
		float resolved=near*(1.-unresolved);
		hue*=1.+resolved*(-.482*tar.r+.356*(tar.g-.5)+.139*(tar.b-.5));
		relief+=resolved*(.00073*tar.b-.0021*tar.r);
#endif
		gloss=.757;
	}else{
		// Tangent normal and height of the granite bed. One exact
		// number of repeats per 23 m span prevents a seam at the joint.
		vec2 uv=p.xz/1.15;
		vec2 a=ds.xz/1.15,b=dt.xz/1.15;
		vec4 rock=textureGrad(ballast,uv,a,b);
		mat3 basis=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
		vec3 look=transpose(basis)*VIEW;
		if(near>.0 && n.y>.7){
			uv+=look.xz/max(.46,look.y)*(.078/1.15)*(rock.r-.381)*near;
			rock=textureGrad(ballast,uv,a,b);
			vec2 slope=(rock.ba*2.-1.)*near;
			NORMAL=normalize(NORMAL+basis*vec3(slope.x,.0,slope.y));
		}
		// A whole 23 m bay shares four vertices. Match the moving
		// geometry locally rather than interpolating across several ties.
		float printed=collapse(VERTEX,normalize(basis[2]),
			.5*VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1][1]),PROJECTION_MATRIX[3][3]);
		// The top of a timber stands 69 mm above the crushed rock.
		// Place the filtered pattern on that plane at oblique angles.
		float offset=.069*look.z/max(.043,abs(look.y));
		float phase=(p.z+offset*printed)*(36./23.);
		float width=clamp(tie_cycles,.014,5.);
		float coverage=(wood_area(phase+.5*width)-wood_area(phase-.5*width))/width;
		float mask=1.-smoothstep(1.131,1.194,abs(p.x));
		coverage=mix(coverage,.37,smoothstep(.47,1.3,tie_cycles));
		vec3 stone=art_color(vec3(1.,.943,.879)*rock.g*1.433);
		vec3 stained=art_color(vec3(.382,.302,.246));
		// A low camera sees the dark front faces where a high one
		// sees stones. Match the baked exposure on the wood itself.
		float front=smoothstep(.07,.47,abs(offset));
		vec3 gap=mix(stone,art_color(vec3(.085,.07,.056)),front);
		vec3 track=mix(gap,stained,coverage);
		hue=mix(stone*(1.-.44*mask*coverage),track,mask*printed);
		occlusion=mix(exposure,.96,mask*printed*coverage);
		gloss=.882-.156*rock.r;
	}
	if(timber_batch>.5){
		// Let the plates and clips merge into the wood before the
		// geometry sinks under the bed. Keep the glints out of the mip.
		float quiet=max(unresolved*.87,smoothstep(.13,.86,settle));
		hue=mix(hue,art_color(vec3(.344,.275,.225)),quiet);
		metal*=1.-quiet;
		gloss=mix(gloss,.788,quiet);
		relief*=1.-quiet;
	}
	if(part>4.5 && part<5.5 && n.y>.7){
		hue=mix(hue,art_color(vec3(.373,.321,.278)),unresolved);
	}
	ALBEDO=hue*(.528+.472*occlusion)*(1.-rain*.228);
	METALLIC=metal;
	ROUGHNESS=clamp(gloss-.192*rain,.119,.952);
	EMISSION=lamp;
	AO=occlusion;
	vec3 x=dFdx(VERTEX),y=dFdy(VERTEX);
	vec3 a=cross(y,NORMAL),b=cross(NORMAL,x);
	float det=dot(x,a);
	NORMAL=normalize(NORMAL-near*sign(det)*(a*dFdx(relief)+b*dFdy(relief))/max(1.e-8,abs(det)));
}
