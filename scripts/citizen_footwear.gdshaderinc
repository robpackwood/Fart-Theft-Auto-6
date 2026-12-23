// Footwear uses the body's bind-space coordinates and the same fabric,
// hide and weave samplers. Side panels remain attached through toe-off.
const int LACING=1;
const int UPPER=22;
const int OUTSOLE=23;
const int PADDED_TOP=24;
const int EYELET=25;

vec3 footwear(vec3 p,vec3 point,int part,vec2 tongue_uv,inout vec3 normal,out vec2 finish) {
	float f=p.z;
	float h=p.y-(.008*smoothstep(.158,.191,f)+.004*smoothstep(.087,.097,-f))*(1.-smoothstep(.012,.061,p.y));
	float side=abs(abs(p.x)-.11+.008*smoothstep(.023,.158,f));
	float freq=max(length(dFdx(p)),length(dFdy(p)));
	float close=1.-smoothstep(.002,.009,freq);
	float trim=1.-smoothstep(.005,.017,freq);
	float wet=wetness*(1.-smoothstep(.01,.24,h));
	bool duty=pattern==DUTY;
	bool work=pattern==FREIGHT || pattern==SHELL;
	bool boot=work || duty || pattern==FLANNEL;
	bool dress=pattern==BLAZER;
	bool beach=pattern==BEACH;
	bool athletic=pattern==VARSITY || pattern==SPORT;
	vec3 charcoal=art_color(vec3(.073,.081,.104));
	vec3 cream=art_color(vec3(.893,.872,.796));
	vec3 rubber=art_color(vec3(.123,.118,.128));
	vec3 wheat=art_color(vec3(.624,.423,.233));
	vec3 hide=art_color(vec3(.357,.211,.147));
	vec3 panel=mix(charcoal,jacket.rgb,.61);
	vec3 trim_color=cream;
	vec3 sole=cream*.87;
	vec3 cord=cream;
	float rough=.71;
	float metal=.0;
	if(duty){
		panel=art_color(vec3(.106,.126,.153));
		trim_color=art_color(vec3(.194,.228,.261));
		sole=charcoal;
		cord=charcoal;
	}else if(boot){
		panel=work?wheat:mix(hide,wheat,.15+.67*blink_phase);
		trim_color=hide*.81;
		sole=mix(charcoal,hide,.23);
		cord=mix(cream,wheat,.67);
	}else if(dress){
		panel=(groom || outfit==1)?charcoal:mix(charcoal,hide,.24+.63*blink_phase);
		sole=charcoal*.8;
		trim_color=panel*.77;
		cord=panel*.45;
	}else if(beach){
		panel=mix(cream,jacket.rgb,.53);
		sole=mix(cream,wheat,.59);
	}else if(outfit==1){
		trim_color=panel;
		panel=cream*.79;
		cord=charcoal;
	}else if(outfit==2){
		trim_color=mix(cream,wheat,.41);
		sole=wheat;
		panel=mix(charcoal,panel,.28);
	}else if(outfit==3){
		trim_color=mix(cream,jacket.rgb,.36);
		panel=charcoal;
		cord=trim_color;
	}
	if(!dress && !boot && !beach){
		if(blink_phase>.74){
			panel=mix(panel,wheat,.48);
			trim_color=mix(cream,charcoal,.71);
			cord=charcoal;
		}else if(blink_phase>.47){
			sole=mix(sole,cream,.81);
			panel=mix(panel,charcoal,.64);
		}
	}
	vec3 result=panel;
	float grain=texture(weave,vec2(p.x+.69*f,h-.53*f)*6.).r-.5;
	if(part==OUTSOLE){
		float bottom=1.-smoothstep(.007,.010,h);
		// Worn rubber edges with a herringbone tread under the toe.
		float tread=abs(fract(f*52.+side*19.)-.5);
		float groove=(1.-smoothstep(.055,.16,tread))*close*bottom;
		float line=1.-smoothstep(.0008,.0019,abs(h-.013));
		result=mix(sole,rubber,bottom);
		result*=1.-.59*groove-.43*trim*line;
		float relief=-groove*.0016-line*trim*.00052;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
		vec3 mould=texture(sole_relief,vec2(.5+side*8.9,f*14.1)).rgb;
		float lugs=bottom*trim;
		result*=1.+lugs*(.54*(mould.b-.63)+.188*(mould.g-.5));
		relief+=.0015*lugs*(mould.b-.58);
#endif
		if(boot){
			float lug=abs(fract(37.*f+13.*h+13.*side)-.5);
			float cleat=(1.-smoothstep(.076,.17,lug))*(1.-smoothstep(.009,.02,h))*close;
			float stitch=stitch_line(h-.027,f+.36*side);
			result=mix(result,trim_color,.26*smoothstep(.018,.021,h));
			result=mix(result,wheat,stitch*(duty?.17:.61));
			result*=1.-.61*cleat;
			relief+=stitch*.00021-.0027*cleat;
		}else if(dress){
			float heel=1.-smoothstep(-.042,-.031,f);
			float stack=sin(h*1218.)*smoothstep(.006,.009,h);
			result=mix(result,panel*(.64+.186*stack*close),heel);
			relief+=heel*stack*.00031*close;
		}else if(beach){
			float braid=cos(f*1049.+abs(fract(h*248.)-.5)*5.);
			result=mix(result,wheat*(1.+braid*.19*close),.66*trim);
			relief+=.0004*braid*close;
		}
		if(athletic && !work){
			float arch=1.-smoothstep(.0,.004,abs(h-.021)+.234*abs(f+.023)-.012);
			result=mix(result,panel,arch*.89);
		}
		result*=.961+.104*grain;
		normal=fabric_relief(point,normal,relief);
		rough=.683;
	}else if(part==LACING){
		result=cord*(.918+.49*grain);
		rough=.92;
	}else if(part==EYELET){
		result=(boot && !duty)?wheat:mix(charcoal,cream,dress?.14:.42);
		rough=.314;
		metal=.77;
	}else if(part==PADDED_TOP){
		result=mix(panel,charcoal,.63)*(.88+.32*grain);
		rough=.87;
	}else{
		// Keep the side of a shoe darker at the welt and under the laces.
		float toe=f-(.123+.54*side-4.67*side*side);
		float heel=-f-.032+.41*(h-.068);
		float tongue=side-.025-.121*(h-.093);
		float opening=smoothstep(.016,.054,f)*(1.-smoothstep(.117,.139,f));
		float lid=(1.-smoothstep(-.002,.002,tongue))*opening;
		float stitch=stitch_line(abs(toe)-.004,side)+stitch_line(abs(heel)-.005,h);
		float join=min(min(abs(heel),abs(toe)),abs(tongue)+.012*(1.-opening));
		float seam=(1.-smoothstep(.0006,.0029,join))*trim;
		float sidewall=smoothstep(.029,.049,side);
		float inset=smoothstep(.03,.05,h)*(1.-smoothstep(.078,.115,h));
		if(boot){
			result=mix(panel,trim_color,.65*smoothstep(.0,.008,heel));
			float binding=1.-smoothstep(.004,.008,abs(tongue-.008));
			result=mix(result,trim_color,binding*.53*opening);
			float guard=1.-smoothstep(.047,.058,h-.09*max(.0,f-.12));
			result=mix(result,rubber,guard*(work?1.:.47));
			result=mix(result,trim_color,smoothstep(.098,.121,h)*.61);
			float fold=abs(h-.085+(f+.044)*.21);
			result*=1.-.31*lid+.08*smoothstep(.111,.163,f)-.24*trim*(1.-smoothstep(.0,.007,fold));
			rough=work?.71:.48;
		}else if(dress){
			float shine=smoothstep(.094,.134,f);
			result*=1.-.17*lid-.14*sidewall+.091*shine;
			rough=.432-.113*shine;
		}else if(beach){
			float stripe=abs(fract((f+.12*h)*44.)-.5);
			float binding=1.-smoothstep(.001,.004,abs(h-.057-.079*f));
			float edge=length(vec2((f-.053)/.11,side/.043));
			float apron=1.-smoothstep(.013,.077,abs(edge-1.));
			float stitching=apron*step(.52,fract(f*154.+side*141.));
			float print_mask=outfit==0?.19:.54;
			result=mix(result,cream,print_mask*(1.-smoothstep(.08,.12,stripe))*trim);
			result=mix(result,trim_color,max(stitching,binding*sidewall)*.74);
		}else{
			// Woven side panels on court shoes and retro runners.
			float diagonal=f-1.03*h+.038;
			float wedge=abs(abs(diagonal)-.021)-.008;
			float band=1.-smoothstep(-.001,.002,wedge);
			float cap=smoothstep(-.002,.002,toe);
			float patch=smoothstep(-.003,.002,heel);
			result=mix(result,trim_color,sidewall*inset*band*(athletic?.78:.09));
			result=mix(result,trim_color,cap*(athletic?.16:.48));
			result=mix(result,trim_color,patch*(athletic?.21:.52));
			if(athletic){
				float port=length(fract(vec2(f*118.,side*136.))-.5);
				float holes=(1.-smoothstep(.07,.221,port))*close;
				result*=1.-holes*.64*smoothstep(.138,.145,f)*(1.-smoothstep(.167,.179,f));
			}
			result*=1.-.36*lid;
			rough=athletic?.56:.77;
		}
		if(!beach && tongue_uv.r>.25 && tongue_uv.r<.9){
			// A filtered version of the same criss-cross pattern takes
			// over as individual cords become smaller than a pixel.
			float row=tongue_uv.r*16.-6.;
			float lane=abs(tongue_uv.g-.5)/(dress?.18:.217);
			float end=pattern==SHELL || pattern==DUTY || pattern==FLANNEL || pattern==FREIGHT?6.:(pattern==VARSITY?5.:4.);
			float bounds=smoothstep(-.13,.06,row)*(1.-smoothstep(end-.06,end+.13,row));
			vec2 q=abs(fract(row+lane*vec2(.5,-.5))-.5);
			float spread=smoothstep(.002,.009,freq);
			float stitch_width=dress?.108:.164;
			float line=1.-smoothstep(stitch_width*.44,stitch_width*1.29+.13*spread,min(q.x,q.y));
			float mask=bounds*(1.-smoothstep(.91,1.07,lane))*smoothstep(.009,.031,f);
			result=mix(result,cord,(.49+.42*spread)*line*mask);
		}
		bool grain_hide=dress || boot || athletic;
		vec3 cleaned=normal;
		float value=dress_surface(p,point,normal,grain_hide,!grain_hide);
		normal=normalize(mix(cleaned,normal,grain_hide?.63:.88));
		result*=1.-.31*seam+.19*stitch*close+value*(grain_hide?.33:.46);
		result*=.72+.28*smoothstep(.021,.059,h);
	}
	finish=vec2(rough-.216*wet,metal);
	return result*(1.-.271*wet);
}
