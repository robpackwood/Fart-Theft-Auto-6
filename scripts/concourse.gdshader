shader_type spatial;
#include "res://scripts/palette.gdshaderinc"
#include "res://scripts/coated_metal.gdshaderinc"
#include "res://scripts/stone_finish.gdshaderinc"
#include "res://scripts/power_grid.gdshaderinc"

#include "res://scripts/island_rays.gdshaderinc"
uniform vec3 line_color;
uniform bool wet;
varying vec3 p;
varying vec3 axis;
varying flat float finish;
varying flat float power;
varying flat vec2 offset;
varying float shade;

void vertex(){
	p=VERTEX;
	axis=NORMAL;
	finish=UV.x;
	shade=UV.y;
	power=city_supply(MODEL_MATRIX[3].xyz);
	vec2 cell=MODEL_MATRIX[3].xz;
	offset=fract(vec2(dot(cell,vec2(.31,.672)),dot(cell,vec2(.238,.459))));
}

float joint(vec2 st,float width,float pixel){
	vec2 edge=abs(fract(st-.5)-.5);
	return 1.-smoothstep(max(.0,width-pixel),width+pixel,min(edge.x,edge.y));
}

void fragment(){
	vec3 n=abs(normalize(axis));
	vec2 plane=n.y>max(n.x,n.z)?p.xz:vec2(n.x>n.z?p.z:p.x,p.y);
	vec2 dx=dFdx(plane),dy=dFdy(plane);
	float pixel=max(length(dFdx(p)),length(dFdy(p)));
	float detail=1.-smoothstep(.006,.048,pixel);
	float medium=1.-smoothstep(.084,.263,pixel);
	float night=1.-smoothstep(.05,.48,gas_sun.w);
	float water=wet?.387+.613*max(.0,axis.y):.0;
	float foot=1.-smoothstep(.096,.677,p.y);
	float wear=detail*(.488+.381*foot);
	vec2 q=plane+offset;
	vec3 paint=COLOR.rgb;
	vec3 glow=vec3(.0);
	float rough=.484;
	float metal=.0;
	float height=.0;
	if(finish<1.5 || (finish>2.5 && finish<3.5) || (finish>6.5 && finish<7.5)){
		// Rolled stainless trim, powder-coated columns and a muted zinc roof.
		bool brushed=finish>.5 && finish<1.5;
		bool zinc=finish>6.5;
		bool glass=zinc && paint.b>paint.r*2.;
		if(finish>2.5 && finish<3.5)paint*=line_color;
		paint=art_color(paint);
		metal=brushed?.63:(zinc?.486:.183);
		rough=brushed?.329:(zinc?.421:.469);
		if(medium>.0){
			paint=metal_finish(paint,q,.32+.661*wear,metal,medium,rough);
			if(zinc){
				vec3 stain=textureGrad(runoff_map,q*.53,dx*.53,dy*.53).rgb;
				paint*=1.-.43*stain.r*medium;
				rough+=.14*stain.g;
				height+=.00084*stain.b;
			}
			if(brushed){
				// Short horizontal strokes. Fade before subpixel scratches alias.
				float grain=cos(plane.y*1599.+1.2*sin(plane.x*57.));
				paint*=1.+.079*grain*(1.-smoothstep(.0007,.0028,pixel));
			}
		}
		if(glass && n.x>.5){
			// A layer of smoked glazing in front of the shaft guides.
			vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
			vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
			vec3 sky=art_color(mix(gas_horizon,gas_sky,smoothstep(-.1,.47,ray.y)));
			if(gas_rt && length(VERTEX)<64.)sky=trace_city(world,ray,.069);
			vec3 eye=transpose(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX))*VIEW;
			float guide=abs(p.z-.228*eye.z/max(abs(eye.x),.292));
			float streak=1.-smoothstep(.022,.032,abs(guide-.361));
			float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
			paint*=.43+.74*streak;
			glow=sky*(.247+.397*rim)*(.94-.21*streak);
			rough=.181;
			metal=.182;
		}
	}else if(finish<2.5){
		paint=stone_finish(art_color(paint),plane,dx,dy,offset,.724,.611,.491,water,.284,height,rough);
		rough+=.217;
		paint*=1.-.221*foot;
	}else if(finish<4.5){
		paint=art_color(paint);
		float front=clamp(dot(NORMAL,VIEW),.0,1.);
		glow=paint*power*(.31+.69*front)*(.52+1.11*night);
		rough=.22;
	}else if(finish<5.5){
		bool yellow=paint.g<.72 && paint.r>.8;
		float edge=smoothstep(3.77,4.375,p.x)+1.-smoothstep(1.93,2.571,p.x);
		water*=.35+.65*edge;
		vec2 uv=vec2(p.x-1.645,p.z+.266);
		float gap=medium*joint(uv/.532,.006,pixel*1.88);
		float seed=fract(dot(floor(uv/.532),vec2(.73,.574)));
		paint=art_color(paint)*(.94+.097*seed);
		rough=yellow?.648:.712;
		paint=stone_finish(paint,plane,dx,dy,offset,.512,.608,.29,water,.519,height,rough);
		paint*=1.-gap*.49;
		height-=gap*.0034;
		if(yellow){
			// Domes on the platform edge have a rounded top and a short bevel.
			vec2 stud=fract((uv-vec2(.024,.0))*vec2(19.48,18.797))-.5;
			float r=length(stud);
			float cap=1.-smoothstep(.172,.263,r);
			height+=detail*.0046*cap;
			paint*=1.+detail*(cap*.19-.223*exp(-487.*(r-.24)*(r-.24)));
			rough-=.158*cap*detail;
		}
	}else{
		// A moulded resin shell in the colour of its line. Subtle wear
		// along the front catches the broad platform lights.
		paint=art_color(paint*line_color);
		vec3 grain=textureGrad(mineral_map,q*2.6,dx*2.6,dy*2.6).rgb;
		float lip=1.-smoothstep(3.79,3.913,p.x);
		paint*=1.+(grain.r-.5)*detail*.16;
		paint+=vec3(.012,.012,.014)*lip;
		height+=detail*.00027*grain.r;
		water*=.222;
		rough=.381+.17*(grain.b-.5);
	}
	ALBEDO=paint*(.517+.483*shade)*(1.-.167*water);
	METALLIC=metal;
	ROUGHNESS=clamp(rough-.211*water,.146,.912);
	AO=shade;
	EMISSION=glow;
	vec3 x=dFdx(VERTEX),y=dFdy(VERTEX);
	vec3 a=cross(y,NORMAL),b=cross(NORMAL,x);
	float det=dot(x,a);
	NORMAL=normalize(NORMAL-detail*sign(det)*(a*dFdx(height)+b*dFdy(height))/max(1.e-8,abs(det)));
}
