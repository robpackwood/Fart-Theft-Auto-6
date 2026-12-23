// Repeat whole Blender sections across the slab or grille. Trim, base
// colour and night lighting still come from the address.
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
#include "res://scripts/roof_felt.gdshaderinc"
uniform sampler2DArray edge_strips:repeat_enable,filter_linear_mipmap_anisotropic;
void clad_edge(vec2 wall,vec2 dx,vec2 dy,vec2 size_m,float choice,bool grille,
		vec3 paint,bool wet,inout vec3 color,inout float metal,inout float rough,out float height_m){
	height_m=.0;
	float px=max(length(dx),length(dy));
	float visible=1.-smoothstep(.044,.19,px);
	if(visible<=.0)return;
	float repeats=max(1.,round(size_m.x/2.048));
	float rows=grille?max(1.,round(size_m.y/.512)):1.;
	float layer=grille?4.+step(.5,choice):floor(choice*3.999);
	vec2 scale=vec2(repeats,rows)/size_m;
	vec2 pos=(wall+.5*size_m)*scale;
	vec2 footprint=(abs(dx)+abs(dy))*scale;
	if(!grille)pos.y=clamp(pos.y,.029,.971);
	vec4 tile=textureGrad(edge_strips,vec3(pos,layer),dx*scale,dy*scale);
	// Keep the final channel a displacement until after filtering.
	float weight=visible;
	if(grille){
		float ends=size_m.y*.5-abs(wall.y);
		weight*=smoothstep(.146,.207+px,ends);
	}
	float grain=clamp(tile.r/.54,.051,1.77);
	vec3 steel=mix(art_color(vec3(.46,.481,.507)),art_color(vec3(.69,.68,.63)),tile.g);
	vec3 finish=mix(paint,steel,tile.b);
	if(layer==3.)finish*=vec3(1.11,1.,.81);
	float joint=1.-smoothstep(.0,.006+.41*footprint.x,.5-abs(fract(pos.x)-.5));
	grain*=1.-.37*joint*(1.-smoothstep(.008,.025,footprint.x));
	color=mix(color,finish*grain*(wet?.866:1.),weight);
	metal=mix(metal,tile.g,weight);
	rough=mix(rough,clamp(.8-.623*tile.g-(wet?.169:.0),.17,.88),weight);
	height_m=(tile.a-.5)*(grille?.079:.053)*weight;
}
#endif
