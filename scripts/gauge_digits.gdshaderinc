float segment(vec2 p,vec2 size,float aa){
	vec2 d=abs(p)-size;
	return 1.-smoothstep(.034-aa,.058+aa,length(max(d,vec2(.0))));
}

float digit(vec2 p,int n,float aa) {
	// Each pair of vertical segments and each horizontal bar can be
	// evaluated once. Sparse spacing keeps their bevels separated.
	int bits=0;
	if(n==0) bits=63;
	if(n==1) bits=6;
	if(n==2) bits=91;
	if(n==3) bits=79;
	if(n==4) bits=102;
	if(n==5) bits=109;
	if(n==6) bits=125;
	if(n==7) bits=7;
	if(n==8) bits=127;
	if(n==9) bits=111;
	if(n==-1) bits=80;
	int h=p.y>.43?1:(p.y<-.43?8:64);
	int v=p.x>.0?(p.y>0.?2:4):(p.y>0.?32:16);
	float flat_bar=segment(vec2(p.x,abs(p.y)-step(.43,abs(p.y))*.86),vec2(.302,.025),aa);
	float side=segment(vec2(abs(p.x)-.396,abs(p.y)-.43),vec2(.025,.332),aa);
	return max((bits&h)!=0?flat_bar:0.,(bits&v)!=0?side:0.);
}

float number(vec2 p,float value,float aa) {
	float slot=round(p.x/1.21);
	int n=int(floor(value/pow(10.,1.-slot)+.0001));
	float visible=step(abs(slot),1.);
	visible*= (n==0 && slot<.5) ? 0.:1.;
	return visible*digit(vec2(p.x-1.21*slot,p.y),n%10,aa);
}

float figures(vec2 p,float value,float aa){
	p.x+=(value<99.5?.605:0.)+(value<9.5?.605:0.);
	return number(p,round(value),aa);
}
