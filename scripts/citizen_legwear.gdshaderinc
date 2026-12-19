// Leg dye and stitching are evaluated in the same rest coordinates as
// the garment. Fabric relief is then remapped through the animated normal.
const int CARGO=26;
const int FLAP=27;

vec3 legwear(vec3 p,int detail,float knee,float grain,float near_detail,inout float relief){
	float h=p.y;
	float x=abs(p.x);
	float side=smoothstep(.109,.155,x);
	float front=smoothstep(.015,.061,p.z);
	float seat=smoothstep(.051,.084,-p.z);
	float seam=p.z-mix(-.017,.009,smoothstep(.205,.605,h));
	float joint=1.-smoothstep(.001,.006,abs(seam));
	float occlusion=.83+.17*smoothstep(.012,.088,x);
	float thread=stitch_line(abs(seam)-.0037,h)*side;
	float center=.107-.017*smoothstep(.49,.782,h);
	vec3 ink=art_color(vec3(.116,.133,.177));
	vec3 grey=art_color(vec3(.32,.34,.39));
	vec3 linen=art_color(vec3(.734,.648,.526));
	vec3 dye=ink;
	relief-=.0012*side*joint;
	if(pattern==BLAZER || groom){
		// A pressed vertical crease catches the light on the front and back.
		float line=abs(x-center);
		float iron=1.-smoothstep(.001,.007,line);
		float crease=iron*max(front,seat)*(1.-smoothstep(.65,.79,h));
		dye=mix(ink,jacket.rgb,outfit==2?.39:.18);
		if(outfit==1 || outfit==3)dye=mix(dye,grey,.27);
		if(groom)dye=art_color(vec3(.092,.076,.132));
		dye*=1.+.23*crease-.21*joint*side;
		relief+=crease*.0014;
	}else if(pattern==DUTY || pattern==FLANNEL || pattern==SHELL || pattern==FREIGHT){
		vec3 moss=art_color(vec3(.274,.29,.229));
		vec3 stone=art_color(vec3(.457,.415,.331));
		dye=mix(moss,stone,blink_phase);
		if(outfit==0)dye=ink;
		if(pattern==SHELL)dye=mix(ink,grey,blink_phase*.42);
		if(pattern==DUTY)dye=art_color(vec3(.086,.137,.206));
		if(pattern==FREIGHT){
			float tape=1.-smoothstep(.012,.015,abs(h-.282));
			float border=1.-smoothstep(.021,.024,abs(h-.282));
			vec3 hi_vis=blink_phase>.63?art_color(vec3(.794,.866,.19)):art_color(vec3(.972,.388,.053));
			dye=mix(ink,hi_vis,border);
			dye=mix(dye,art_color(vec3(.817,.84,.808)),tape);
		}
		dye*=1.+.063*knee-.29*joint*side;
		if(detail==CARGO || detail==FLAP){
			float box=abs(p.z-.005);
			float fold=1.-smoothstep(.001,.006,abs(box-.023));
			float edge=stitch_line(h-(detail==FLAP?.65:.553),p.z);
			relief+=.0022*fold;
			dye*=.9-.22*fold+.17*edge;
			if(detail==FLAP){
				float stud=length(vec2(box-.035,h-.663));
				dye*=1.12-.72*(1.-smoothstep(.002,.006,stud));
			}
		}
	}else if(pattern==SPORT || pattern==SWEATSHIRT){
		// Soft cuff and side tape run around the outside of each leg.
		dye=mix(ink,grey,.21+.65*blink_phase);
		if(pattern==SPORT && outfit!=1)dye=mix(ink,jacket.rgb,.32);
		if(pattern==SPORT){
			float track=side*(1.-smoothstep(.008,.011,abs(seam)));
			float rim=side*(1.-smoothstep(.001,.003,abs(abs(seam)-.013)));
			vec3 light=mix(linen,jacket.rgb,.38);
			dye=mix(dye,light,.71*track+.49*rim);
		}
		float rib=sin((x+p.z*.74)*624.)*(1.-smoothstep(.001,.004,fwidth(x+p.z*.74)));
		float cuff=1.-smoothstep(.154,.16,h);
		dye*=1.-cuff*(.29+.114*rib)-.14*joint*side;
	}else{
		// Stone wash fades across the kneecap. Wash lines radiate from
		// the fly and become narrower behind the knee as it folds.
		vec3 wash=art_color(vec3(.527,.608,.707));
		dye=art_color(vec3(.118,.185,.292));
		if(outfit==1)dye=art_color(vec3(.22,.334,.428));
		if(outfit==2)dye=art_color(vec3(.252,.231,.232));
		if(outfit==3)dye=ink;
		float whisker=h+.41*x-.68*x*x;
		float ridge=cos(whisker*211.+sin(x*111.+blink_phase)*.41+grain);
		float thigh=smoothstep(.625,.771,h)*front;
		float crease=sin(h*147.+x*16.+sin(x*55.)+blink_phase);
		float even_patch=1.-smoothstep(.018,.076,abs(x-center));
		float fade=front*even_patch*(.58*knee+.3*smoothstep(.45,.67,h));
		dye=mix(dye,wash,fade*(.22+.25*blink_phase));
		dye*=1.+(.098*thigh*ridge+.079*knee*seat*crease)*near_detail;
		dye*=1.-.26*joint*side;
		float hem=pattern==VARSITY?.146:.116;
		float cuff=stitch_line(h-hem,x+.49*p.z);
		// Curved inset pocket and pointed patch pocket on the seat.
		float rear=max(abs(x-.092)-.047,abs(h-.766+.29*abs(x-.092))-.051);
		float edge=(1.-smoothstep(.001,.004,abs(rear)))*seat;
		float mouth=(1.-smoothstep(.001,.006,abs(h-.925+x*.94)))*front*smoothstep(.082,.118,x);
		relief+=.0017*edge-.0018*mouth;
		float hemstitch=max(cuff,thread)+stitch_line(rear+.005,x+h)*seat;
		dye=mix(dye,linen,clamp(.34*hemstitch,.0,.4));
		dye*=1.-.31*edge-.39*mouth;
	}
	float rise=smoothstep(.701,.789,h);
	float seam_line=(1.-smoothstep(.0007,.004,x))*rise;
	relief-=.0012*seam_line;
	return dye*occlusion*(1.-.31*seam_line);
}
