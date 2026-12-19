// Project the follicle density per square metre, independent of UV stretch.
// A single root's interpolated blink, smile and jaw weights are shared by
// the entire strand so the hair follows a moving cheek without shearing.
'use strict';
const {sqrt,abs,min,hypot,floor,sign}=Math;
const {cross,minus,unit,add}=require('./scalp.cjs');
module.exports=function whiskers(base,groom){
  const {verts:v,index:idx,channels}=base;
  let seed=461839;
  function rand(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
  const point=(i,j=0)=>v.slice(i*10+j,i*10+j+3);
  for(let f=0;f<idx.length;f+=3){
    const i=idx[f],j=idx[f+1],k=idx[f+2];
    if(v[10*i+8]!==0 || v[10*i+1]>.109 || v[10*i+1]<-.019 || v[10*i+2]<.004)continue;
    const a=point(i),b=point(j),c=point(k);
    const area=.5*hypot(...cross(minus(b,a),minus(c,a)));
    const count=min(80,floor(area*266000+rand()));
    for(let m=0;m<count;m++){
      const u=sqrt(rand()),t=rand();
      const blend=(a,b,c)=>a.map((r,l)=>r*(1-u)+u*((1-t)*b[l]+t*c[l]));
      const p=blend(a,b,c),x=abs(p[0]),y=p[1],z=p[2];
      if(y<-.014||x>.075||z<.014)continue;
      const upper=y>.041&&y<.063&&x<.029&&z>.081;
      const jaw=y<.039+.044*(x/.069)**2&&z>.028;
      const side=x>.058&&y<.103&&z<.053&&z>.016;
      if(!upper&&!jaw&&!side)continue;
      if(y<.012&&z<.046)continue;
      if(hypot(x/.024,(y-.038)/.012)<1.)continue;
      const n=unit(blend(point(i,3),point(j,3),point(k,3)));
      if(n[1]>.46)continue;
      const weight=channels.map(ch=>blend(ch.slice(4*i,4*i+4),ch.slice(4*j,4*j+4),ch.slice(4*k,4*k+4)));
      const across=unit(cross([.27*sign(p[0]),-.93,-.13],n));
      const start=groom.count(),tone=rand(),width=.000129+.000164*rand();
      for(let end of [0,1])for(let side of (end?[.5]:[0,1])){
        const q=add(p,across,(side-.5)*2*width*(end?.112:1));
        groom.verts.push(...add(q,n,end?.00023:-.00008),...n,side,end,7,tone);
        weight.forEach((w,s)=>groom.channels[s].push(...w));
      }
      groom.index.push(start,start+1,start+2);
    }
  }
};
