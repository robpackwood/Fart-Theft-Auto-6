shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/millwork.gdshaderinc"

// Venue mesh tags are authored in metres. The same material is shared
// between branches. Floor reflections and contact shading are in room space.
uniform sampler2D botanical:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform bool residence=false;
uniform bool branch=false;
uniform float pocket=100.;
uniform vec4 units[16];
uniform int count_units=0;
uniform bool clerestory=false;
uniform sampler2D skyline_view:source_color,filter_linear,repeat_disable;
// Width, sill, opening height and distance to the glazing, in metres.
uniform vec4 aperture=vec4(.0);
uniform bool full_window=false;
varying vec3 sunlight;
global uniform vec4 gas_sun;
uniform sampler2D cover:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 pos;
varying vec3 normal_room;
varying vec3 look;
void vertex(){
	if(UV.x>41.5&&UV.x<43.5){
		// Gentle movement from the vents, pinned to the stem.
		VERTEX.x+=UV2.y*UV2.y*(.008*sin(TIME*1.53+VERTEX.y*1.29+VERTEX.z)+.004*sin(TIME*2.856+VERTEX.z*3.));
	}
	pos=VERTEX;
	sunlight=transpose(mat3(MODEL_MATRIX))*gas_sun.xyz;
	VERTEX.x=min(VERTEX.x,pocket);
	normal_room=NORMAL;
	look=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz-VERTEX;
}
float hash2(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 cell=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(cell),hash2(cell+vec2(1.,0.)),f.x),
		mix(hash2(cell+vec2(0.,1.)),hash2(cell+vec2(1.)),f.x),f.y);
}
float mark(float k,float pick){return 1.-step(.45,abs(pick-k));}
void fragment(){
	float brush=mark(11.,UV.x);
	float mirror=mark(13.,UV.x);
	float metal=mark(2.,UV.x)+brush+mirror;
	float lamp=mark(3.,UV.x);
	float wood=mark(4.,UV.x);
	float leather=mark(5.,UV.x)+mark(1.,UV.x)*.32;
	vec3 n=normalize(normal_room);
	vec3 v=normalize(look);
	vec3 r=reflect(-v,n);
	float rim=pow(1.-clamp(dot(n,v),0.,1.),3.);
	vec2 p=abs(n.y)>.6?pos.xz:(abs(n.x)>.6?pos.zy:pos.xy);
	float near_detail=1.-smoothstep(.0015,.016,length(fwidth(p)));
	float coarse=noise(p*6.);
	float fleck=(noise(p*178.)-.5)*near_detail;
	float rub=noise(p*36.);
	float cut=noise(p*vec2(8.,62.));
	float brightness=.91+.067*coarse+.054*rub+.12*fleck;
	if(wood>.5){
		vec2 rings=p.yx+vec2(0.,sin(p.x*16.+coarse)*.003);
		float curl=noise(rings*vec2(2.,21.));
		brightness*=.74+.30*curl+.17*noise(rings*vec2(8.,92.))+.11*near_detail*sin(550.*rings.y+22.*curl);
	}
	float tiles=step(.93,n.y)*(1.-smoothstep(.17,.20,pos.y));
	float ao=1.;
	// Feet, toe boards, wall joints and recessed cabinet seams.
	if(branch && tiles>0.){
		float edge=min(extent.x-abs(pos.x),extent.y-abs(pos.z));
		ao*=.57+.43*smoothstep(0.,.53,edge);
		brightness*=.92+.08*cut;
	}else if(tiles>.0){
		float edge=residence?min(5.17-abs(pos.x),3.87-abs(pos.z)):min(4.09-abs(pos.x),min(pos.z+2.43,4.40-pos.z));
		float toe=length(max(abs(pos.xz-vec2(0.,-.16))-vec2(2.19,.45),vec2(0.)));
		ao*=.52+.48*smoothstep(-.1,.46,residence?edge:min(edge,toe));
		if(!residence)ao*=.68+.32*(1.-smoothstep(1.62,2.33,abs(pos.x)));
		brightness*=.83+.11*cut;
	}
	if(abs(n.y)<.36){
		ao*=.64+.36*smoothstep(.145,.405,pos.y);
		ao*=.72+.28*smoothstep(.0,.32,(branch?3.02:(residence?3.077:2.343))-pos.y);
	}
	vec3 paint=art_color(COLOR.rgb);
	if(residence){
		if(mark(7.,UV.x)>.5||mark(5.,UV.x)>.5){
			brightness*=.57+.86*texture(cover,p*2.9).r;
			tiles=.0;
		}
		if(lamp>.5&&abs(pos.x)>4.9){
			float daylight=smoothstep(.03,.55,gas_sun.w);
			paint=mix(art_color(vec3(.053,.123,.26)),paint,daylight);
			lamp*=.53+.43*daylight;
		}
		if(n.y>.97&&pos.y<.22){
			float v=length(max(abs(pos.xz-vec2(-3.253,-2.347))-vec2(.996,1.225),vec2(.0)));
			float w=length(max(abs(pos.xz-vec2(3.126,3.014))-vec2(1.511,.544),vec2(.0)));
			ao*=.45+.55*smoothstep(.0,.43,min(w,v));
		}
	}
	float daylight_patch=0.;
	if(tiles>.0&&count_units>0){
		float nearest=10.;
		for(int i=0;i<count_units;i++){
			vec4 bounds=units[i];
			vec2 gap=abs(pos.xz-bounds.xy)-bounds.zw;
			nearest=min(nearest,length(max(gap,vec2(0.)))+min(.0,max(gap.x,gap.y)));
		}
		float penumbra=smoothstep(-.147,.492,nearest);
		float contact=smoothstep(-.071,.073,nearest);
		ao*=(.70+.30*penumbra)*(.84+.16*contact);
		if(clerestory&&sunlight.z<-.04){
			float run=(pos.z+extent.y)/-sunlight.z;
			vec2 at=pos.xy+run*sunlight.xy;
			float sunlit=smoothstep(.22,.39,at.y)*(1.-smoothstep(2.53,2.89,at.y));
			sunlit*=1.-smoothstep(extent.x-.51,extent.x-.16,abs(at.x));
			float width=(2.*extent.x-.50)/(2.*clamp(floor(extent.x*.72+.5),2.,5.)+1.);
			float blind=abs(fract(at.x/width)-.5);
			daylight_patch=sunlit*mix(.41,1.,smoothstep(.0,.086+.014*run,blind))*gas_sun.w*penumbra;
		}
	}
	// Material-specific roughness and surface gradients follow the object.
	float relief=.0;
	float gloss=.0;
	vec2 local=p+phase;
	if(UV.x>41.5&&UV.x<45.5){
		if(UV.x<43.5){
			float pale=mark(43.,UV.x);
			vec2 xy=vec2(.5+(UV2.x-.5)*(.894-.19*abs(2.*UV2.y-1.)),.976-.94*UV2.y);
			vec3 leaf=texture(botanical,(vec2(pale,0.)+xy)*.5).rgb;
			paint=mix(leaf,paint,.224)*(.717+.363*UV2.y);
			relief=.00074*luma_mat(leaf);
			lamp+=.092*UV2.y;
			gloss=.144;
		}else{
			vec2 coord=local*(UV.x>44.5?2.81:3.17);
			vec2 tap=.017+.966*abs(fract(coord*.5)*2.-1.);
			vec3 gravel=textureGrad(botanical,(tap+vec2(mark(45.,UV.x),1.))*.5,dFdx(coord)*.483,dFdy(coord)*.483).rgb;
			paint=gravel*.881;
			relief=.00332*luma_mat(gravel);
			gloss=UV.x>44.5?.091:-.23;
		}
	}else if(UV.x>25.5&&UV.x<41.5){
		// Wallpaper continues around a corner. Use a finer mapping for the
		// warp and weft of the actual upholstery, independent of the print.
		float cell=floor(UV.x+.5)-26.;
		vec2 slot=vec2(mod(cell,4.),floor(cell*.25));
		bool ceramic=slot.y==1.;
		bool linen=slot.y>=2.;
		bool threads=slot.y==2.;
		float scale=ceramic?1.248:(linen?(threads?4.32:1.49):.676);
		if(cell==12.)scale=.84;
		vec2 coord=local*scale;
		if(ceramic) coord=p*scale;
		if(!linen && abs(n.y)<.5)coord.y=-coord.y;
		vec2 land=abs(fract(coord*.5)*2.-1.);
		vec2 inside=.021+.958*land;
		vec3 dye=textureGrad(swatches,(slot+inside)*.25,dFdx(coord)*.2395,dFdy(coord)*.2395).rgb;
		float lightness=luma_mat(dye);
		vec3 print_tint=paint;
		if(threads&&cell!=8.){
			vec3 average=cell==9.?vec3(.879,.793,.69):cell==10.?vec3(.58,.375,.21):vec3(.385,.377,.34);
			float yarn=balanced(dye,average);
			paint*=.457+.543*yarn;
		}else{
			paint=dye*mix(vec3(1.),print_tint,linen?.177:.089);
		}
		if(linen){
			float weft=balanced(texture(twill,local*2.49).rgb,vec3(.515));
			paint*=.83+.17*weft;
			relief=.00104*lightness+.00028*weft;
			gloss=-.214;
		}else if(ceramic){
			float gap=1.-smoothstep(.0,.008,min(min(land.x,land.y),min(1.-land.x,1.-land.y)));
			paint=mix(paint,art_color(vec3(.735,.699,.632)),gap);
			relief=-.00143*gap+.00043*lightness;
			gloss=.213-.18*gap;
		}else{
			relief=.000347*lightness+.00021*fleck;
			gloss=cell==2.?.115*lightness:-.059;
		}
	}else if(UV.x>20.5&&UV.x<24.5){
		// Reed, cement, glazed ceramic and basalt. Match metre-scale tiles
		// across adjacent pieces, including the soffits and returns.
		float cane=mark(21.,UV.x);
		float cement=mark(22.,UV.x);
		float glazed=mark(23.,UV.x);
		float stone=mark(24.,UV.x);
		vec2 side=vec2(cement+stone,glazed+stone);
		vec2 coord=p*(4.7*cane+.798*cement+.964*glazed+.59*stone);
		if(stone>.5||cane>.5)coord+=phase;
		vec2 atlas_uv=(side+.011+.978*abs(fract(coord*.5)*2.-1.))*.5;
		vec3 pattern=textureGrad(courtyard,atlas_uv,dFdx(coord)*.489,dFdy(coord)*.489).rgb;
		paint=pattern*mix(vec3(1.),paint,.21);
		relief=luma_mat(pattern)*(.00122*cane+.00041*cement-.00157*glazed+.00042*stone);
		gloss=.061*cement+.248*glazed+.19*stone-.13*cane;
	}else if(mark(25.,UV.x)>.5){
		float day=smoothstep(.0,.59,gas_sun.w);
		paint=mix(art_color(vec3(.053,.113,.224)),paint*(.73+.27*pos.y*.4),day);
		lamp=.31+day*.49;
		gloss=.274;
	}else if(wood>.5){
		vec2 pl=abs(n.y)>.92?local.yx:local;
		if(tiles>.5)pl+=vec2(.373,.615)*floor(pos.x/.219);
		vec3 veneer=stock(pl*vec2(.49,1.13)+.015*coarse,vec2(.0));
		float ring=balanced(veneer,vec3(.532,.317,.206));
		paint*=mix(1.,ring,.49);
		relief=.00076*ring;
		gloss=.042*ring;
	}else if(brush+mirror>.5){
		vec3 steel=stock(local*.98,vec2(1.));
		float line=balanced(steel,vec3(.74));
		paint*=.49+.51*line;
		relief=.00027*line;
		gloss=.034+.053*mirror;
		// Long vertical strip reflections in rolled metal.
		vec3 room=art_color(mix(vec3(.171,.187,.216),vec3(.85,.81,.725),smoothstep(-.7,.3,r.y)));
		float streak=pow(max(.0,cos(r.x*6.14+r.z*.9)),10.);
		paint=mix(paint,room+art_color(vec3(.58,.513,.429))*streak,.27+mirror*.45);
	}else if(mark(12.,UV.x)>.5||mark(15.,UV.x)>.5||(tiles>.5&&stone_type<1.5)){
		bool aggregate=mark(15.,UV.x)>.5||(mark(12.,UV.x)<.5&&stone_type<.5);
		vec3 slab=stock(local*(aggregate?1.36:.402)+.034*coarse,aggregate?vec2(0.,1.):vec2(1.,0.));
		float veins=balanced(slab,vec3(.873,.848,.8));
		paint*=.28+.72*veins;
		gloss=.136;
		relief=.00023*veins;
	}else if(mark(16.,UV.x)>.5||mark(7.,UV.x)>.5||(tiles>.5&&stone_type>1.5)){
		vec3 fibre=texture(twill,local*3.15).rgb;
		float thread=balanced(fibre,vec3(.462));
		paint*=.58+.42*thread;
		gloss=-.244;
		relief=.00058*thread;
	}else if(mark(5.,UV.x)>.5){
		float hide=balanced(texture(grain,local*1.8).rgb,vec3(.48,.31,.181));
		paint*=.63+.37*hide;
		relief=.00038*hide+.00031*texture(grain_n,local*1.8).r;
	}else if(mark(17.,UV.x)>.5){
		paint=mix(paint,lining,.23)*(.92+.16*rub+.064*fleck);
		relief=.00074*fleck;
	}else if(mark(18.,UV.x)>.5){
		paint=texture(prints,UV2).rgb;
		brightness=1.;
		gloss=-.154;
	}else if(mark(19.,UV.x)>.5){
		// Fine-flecked acoustic plaster.
		paint*=.94+.092*noise(p*76.)+.161*fleck;
		relief=.00098*fleck;
	}else if(mark(20.,UV.x)>.5){
		float rib=1.-smoothstep(.012,.047,UV2.x);
		float veins=pow(.5+.5*cos((UV2.y-UV2.x*.148)*62.),12.);
		paint*=.76+.34*UV2.y+.14*veins+.44*rib+.12*fleck;
		relief=.00073*(rib+veins*.26);
		gloss=.159;
	}
	NORMAL=relief_normal(NORMAL,VERTEX,relief*near_detail);
	ALBEDO=paint*(brightness*ao*(.94-.19*tiles));
	float shine=clamp(.039+.21*metal+.032*wood+.094*rim+.039*tiles-.028*leather-.12*mark(16.,UV.x),.0,.47);
	vec3 bounce=vec3(.0);
	if(r.y>.08){
		vec2 q=pos.xz+r.xz*(2.27-pos.y)/r.y;
		vec2 d=abs(mod(q+vec2(1.1,.9),vec2(2.2,1.8))-vec2(1.1,.9))-vec2(.53,.14);
		float panel=1.-smoothstep(-.035,.08+tiles*.22,length(max(d,vec2(0.))));
		bounce=vec3(1.,.887,.683)*panel*(1.-smoothstep(2.9,4.9,length(q-vec2(0.,1.))));
	}
	// Intersect a reflected floor ray with the real pane. Reuse the
	// through-glass buffer and mask the spandrel and mullion positions.
	vec3 reflected=vec3(.0);
	if (full_window && tiles>.5 && r.z<-.065 && gloss>=.0 &&
			(wood>.5 || mark(12.,UV.x)>.5 || mark(15.,UV.x)>.5 || mark(24.,UV.x)>.5)){
		vec2 point=pos.xy-r.xy*(pos.z+aperture.w)/r.z;
		vec2 uv=vec2(.5+point.x/aperture.x,1.-(point.y-aperture.y)/aperture.z);
		vec2 margin=min(uv,1.-uv)*aperture.xz;
		float mask=smoothstep(.018,.137,min(margin.x,margin.y));
		float bars=2.*clamp(floor(extent.x*.72+.5),2.,5.)+1.;
		float edge=abs(fract(uv.x*bars+.5)-.5)*aperture.x/bars;
		mask*=.18+.82*smoothstep(.011,.089,edge);
		float blur=wood>.5?.014:.006;
		uv+=vec2(fleck,rub-.5)*blur;
		vec3 city=texture(skyline_view,uv).rgb*.46;
		city+=texture(skyline_view,uv+vec2(-.0017,blur)).rgb*.27;
		city+=texture(skyline_view,uv+vec2(.0017,-blur)).rgb*.27;
		float response=mask*(.063+.413*rim)*(wood>.5?.61:1.)*(.84+.23*cut);
		reflected=city*response;
		ALBEDO*=1.-response*.77;
	}
	EMISSION=(reflected+paint*(.083+lamp*1.57)+paint*vec3(1.,.91,.71)*daylight_patch*.69+art_color(bounce)*shine*(.84+.21*cut)+art_color(vec3(.39,.57,.83))*rim*metal*.44)*ao;
	ROUGHNESS=clamp(.51+.15*leather-.15*tiles-.26*metal-.068*wood+.14*(rub-.5)+.05*fleck-gloss,.094,.914);
	METALLIC=metal*.7;
	SPECULAR=.23+.28*metal+.18*tiles;
}
