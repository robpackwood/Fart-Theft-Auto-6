shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://scripts/palette.gdshaderinc"

uniform sampler2D canvas_fibres:repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec4 dye:source_color;
uniform vec4 welt:source_color;
varying vec3 cut;

void vertex(){
	cut=CUSTOM0.xyz;
}

void fragment(){
	int part=int(round(UV2.x));
	vec2 weave=vec2(cut.z-cut.x*.53,cut.y);
	vec3 thread=texture(canvas_fibres,weave*2.82).rgb;
	vec3 linen=art_color(vec3(.887,.829,.688));
	vec3 ink=dye.rgb;
	vec2 edge=min(UV,vec2(1.)-UV);
	float width=part==0?.356:part==3?.214:.042;
	float height=part==0?.492:part==3?.106:.564;
	float border=min(width*edge.x,height*edge.y);
	if(part==1){
		ink=mix(ink,art_color(vec3(.104,.117,.128)),.42);
		if(cut.y<.987)border=edge.y*.039;
	}
	if(part==3){
		ink*=.86;
		border=min(border,abs(UV.x-.5)*width);
	}
	float hem=1.-smoothstep(.004,.007,border);
	float pixel=max(.00034,fwidth(border));
	float stitch=1.-smoothstep(.00018,.00062+pixel,abs(border-.0031));
	float phase=(edge.x*width<edge.y*height?cut.y:cut.z)*235.;
	float row=cos(phase*6.28318)*(1.-smoothstep(.13,.46,fwidth(phase)));
	vec3 cloth=mix(ink,linen,.138);
	cloth*=1.-.36*hem;
	cloth=mix(cloth,linen,stitch*(.41+.19*row)*(1.-smoothstep(.001,.005,pixel)));
	if(part==0){
		// Coloured binding and two woven bars on the bib.
		float y=abs(cut.y-1.218);
		float stripes=1.-smoothstep(.002,.0032+pixel,abs(y-.005));
		cloth=mix(cloth,welt.rgb,.79*stripes);
		float box=1.-smoothstep(.023,.024+pixel,length(vec2(cut.z,cut.y-1.139)));
		float pip=abs(length(vec2(cut.z,cut.y-1.139))-.017);
		float ring=1.-smoothstep(.0006,.0017+pixel,pip);
		float bean=1.-smoothstep(.005,.007+pixel,length(vec2(.53*cut.z,cut.y-1.139-.53*cut.z)));
		cloth=mix(cloth,linen,.65*box);
		cloth=mix(cloth,ink,clamp(ring+bean,.0,1.));
	}
	float metal=part==2?1.:.0;
	ALBEDO=mix(cloth*(.69+.44*thread.b+.117*thread.r),art_color(vec3(.817,.536,.224)),metal);
	ROUGHNESS=mix(.887,.26,metal);
	METALLIC=.81*metal;
	NORMAL=normalize(NORMAL+vec3(thread.rg-.5,.0)*.116*(1.-metal));
}
