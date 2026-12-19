// The two head families share mouth UVs but have different landmarks.
// Use the lip loops themselves to move the seam with speech, including
// the inward turn at the edge of a smile. All positions are bind space.
void resident_skin(vec2 at,vec2 uv, float face,float lip,float cheek,
		float grain,float fine,float ridges,float stubble_mask, inout vec3 skin,inout float ao) {
	float dark=skin_depth;
	vec3 tone=resident_tone.rgb*(1.+.11*grain+.064*fine);
	// The secondary scan can carry a different undertone, especially at
	// the tip of the nose. Match chroma to the body while retaining the
	// scan's local contrast, including freckles and the folds of the ear.
	vec3 luma=vec3(.27,.62,.11);
	float value=dot(skin,luma)/max(.001,dot(tone,luma));
	vec3 matched=tone*mix(1.,clamp(value,.51,1.46),.64);
	float nostril=oval(at,vec2(.009,.067),vec2(.014,.006))*face;
	float tip=oval(at,vec2(.0,.076),vec2(.018,.014))*face;
	float eyes=oval(at,vec2(iris_center,.11),vec2(.021,.009))*face;
	float weight=.21+.204*dark+.071*cheek+(.17+.141*dark)*tip;
	weight*=1.-.91*max(max(eyes,nostril),max(stubble_mask,lip));
	skin=mix(skin,matched,weight);
	skin*=mix(vec3(.985,1.041,1.052),vec3(.955,1.054,1.086),dark);
	// Vary the warm cheek and cooler thin skin beneath the eyes with
	// each resident's complexion. Reuse filtered pigment from the scan.
	float pad=oval(at,vec2(iris_center+.004,.098),vec2(.021,.0065))*face;
	skin*=1.+vec3(-.064,-.061,.016)*pad*(.58+.62*age)
		+vec3(.028,-.031,-.009)*cheek*(.79+.39*nuance.z+fine);
	float centre=mouth_height;
	float delta=at.y-centre;
	float chin=smoothstep(-.022,-.006,delta);
	float around=face*chin*(1.-smoothstep(.01,.024,delta))*(1.-smoothstep(.02,.038,at.x));
	float width=smoothstep(.008,.024,at.x);
	float uv_lip=uv.x;
	float bottom=smoothstep(.735,.769,uv_lip);
	float fold=exp(-pow(abs(at.x-.005)*238.,2.));
	float turn=(1.-width)*(.0011*nuance.x-.0023*fold);
	float margin=.708+.012*width+turn;
	float edge=smoothstep(margin,margin+.012,uv_lip)*(1.-smoothstep(.786-.008*width,.796-.008*width,uv_lip));
	edge*=1.-smoothstep(.015,.026,at.x);
	float seam=smoothstep(.735+.008*width,.749+.004*width,uv_lip)
		*(1.-smoothstep(.759-.003*width,.778-.009*width,uv_lip));
	// Keep lip pigment tied to the resident's palette. The lower lip
	// catches more light, while the upper lip retains more pigmentation.
	vec3 blush=art_color(mix(vec3(.716,.423,.393),vec3(.49,.269,.246),dark));
	vec3 vermilion=mix(tone,blush,.48+.178*bottom+.116*nuance.y);
	vermilion*=.858+.167*bottom+.146*grain+.086*fine+.054*ridges;
	vec3 flesh=mix(tone,skin,.38+.29*stubble_mask);
	vec3 natural=mix(flesh,vermilion,edge);
	float line=seam*(1.-smoothstep(.016,.026,at.x));
	natural*=1.-.256*line;
	natural*=1.-.109*oval(at,vec2(.022,centre),vec2(.005,.003));
	skin=mix(skin,natural,.706*around);
	// Preserve cavity shading towards the corners during speech.
	ao=mix(ao,.959-.192*line,around*(.31+.299*edge)*(1.-.42*width));
	// The rim of the nostril and the philtrum have very different gloss.
	float upper=oval(at,vec2(.005,centre+.014),vec2(.013,.005))*face;
	skin=mix(skin,flesh*(1.-.1*stubble_mask),.38*upper);
}
