// Shoulder-length cut. Each column starts at the part, combs over the
// fitted crown and then sweeps behind a shoulder. Dimensions in mm.
'use strict';
const {sin,cos,PI,abs,exp,min,max,hypot,floor}=Math;
const {cross,dot,minus,add,unit,smooth}=require('./scalp.cjs');
const mix=(a,b,t)=>a+(b-a)*t;
const bell=x=>exp(-x*x);
const clamp=(v,a=0,b=1)=>max(a,min(v,b));
const tau=PI*2;
function cubic(points,t) {
  const idx=clamp(t)*(points.length-1),i=floor(idx);
  const x=idx-i,a=points[max(0,i-1)],b=points[i],c=points[min(i+1,points.length-1)],d=points[min(i+2,points.length-1)];
  return b.map((v,k)=>v+x*.5*(c[k]-a[k]+x*(2*a[k]-5*v+4*c[k]-d[k]+x*(-a[k]+3*v-3*c[k]+d[k]))));
}
const locks=[
  [[26,165,89],[16,172,99],[-9,171,104],[-41,155,98],[-60,129,83],[-66,102,73],[-66,56,62],[-70,22,46],[-79,-6,13],[-86,-26,-21],[-84,-41,-51],[-79,-62,-87],[-74,-79,-104]],
  [[25,174,86],[14,189,98],[-19,195,101],[-50,179,94],[-69,149,86],[-82,112,73],[-86,70,60],[-88,35,47],[-88,-4,21],[-88,-33,-14],[-87,-55,-58],[-88,-78,-89],[-86,-103,-115]],
  [[24,193,73],[9,215,81],[-28,218,83],[-60,199,76],[-82,168,65],[-93,123,54],[-97,80,44],[-98,38,32],[-100,-6,9],[-100,-40,-27],[-98,-66,-64],[-102,-91,-96],[-100,-129,-126]],
  [[21,212,52],[0,236,55],[-34,232,52],[-65,211,45],[-88,173,38],[-99,131,24],[-102,81,13],[-103,43,-2],[-104,-2,-21],[-103,-35,-56],[-110,-76,-87],[-119,-119,-124],[-121,-162,-154]],
  [[18,224,17],[-4,242,10],[-41,238,8],[-69,212,2],[-87,177,-8],[-99,129,-22],[-105,89,-33],[-107,48,-42],[-111,-9,-61],[-116,-54,-91],[-119,-91,-120],[-118,-137,-150],[-107,-181,-164]],
  [[14,225,-9],[-10,239,-24],[-44,230,-41],[-69,201,-48],[-82,165,-58],[-89,124,-63],[-94,86,-72],[-98,41,-84],[-99,-8,-97],[-104,-51,-119],[-108,-105,-147],[-106,-146,-166],[-96,-180,-177]],
  [[9,218,-30],[-9,229,-46],[-34,210,-75],[-48,187,-85],[-54,152,-96],[-59,120,-102],[-62,81,-106],[-65,37,-114],[-69,-11,-131],[-74,-58,-151],[-74,-96,-173],[-71,-142,-186],[-61,-173,-189]],
  [[0,211,-44],[0,219,-58],[0,205,-89],[0,178,-101],[0,146,-109],[0,110,-114],[0,70,-121],[0,34,-129],[0,-11,-142],[0,-58,-160],[0,-104,-179],[0,-148,-193],[0,-188,-198]]
];
const second=[
  [[26,165,89],[36,168,95],[46,164,94],[56,155,85],[62,141,76],[67,118,67],[69,88,57],[69,52,49],[72,20,28],[75,-2,8],[77,-25,-22],[79,-40,-58],[80,-58,-79]],
  [[25,174,86],[36,182,94],[50,174,92],[62,158,82],[72,136,71],[77,103,64],[78,74,55],[82,42,40],[83,7,17],[86,-25,-16],[85,-46,-54],[85,-70,-82],[90,-95,-109]],
  [[24,193,73],[37,200,76],[53,191,75],[68,178,72],[79,157,65],[87,126,49],[92,81,41],[94,41,25],[94,6,5],[96,-24,-29],[100,-51,-66],[98,-96,-103],[91,-129,-128]]
];
for(let i=3;i<locks.length;i++)second.push(locks[i].map(([x,y,z],j)=>{
  const side=1-smooth(5,7,i);
  const w=smooth(0,5,j);
  return [mix(x,abs(x),smooth(0,1,j))*mix(1,.96,w*side),y-side*(4.5*bell((j-2)/2)+3*w)*smooth(0,1,j),z-side*4.5*sin(PI*w)];
}));
module.exports=function style(base,groom) {
  let seed=410623;
  function rand(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
  function raw(side,u,t) {
    const guides=side>0?second:locks;
    const blend=smooth(0,.18,t)*(.67+.33*smooth(.16,.74,t));
    const roll=u*7.48+side*.43;
    const shoulder=smooth(.42,.96,t);
    const wind=t*7.26;
    const edge=1-smooth(.01,.28,u);
    const parcel=sin(roll*15.+.91*cos(3.*roll)+2.3*t);
    const wave=sin(roll*9.47+1.13*sin(4.11*roll)+2.17*t);
    const mass=(.4+1.67*wave+.66*parcel+.89*sin(23.*roll+3.1*t))*blend;
    const fall=smooth(.32,.98,t)*(1-smooth(.865,1,u));
    const loft=1.64*wave+2.12*parcel;
    const loose=.021*parcel+.024*wave+.036*sin(roll*2.72);
    const sample=clamp(t+loose*smooth(.72,1.,t)*.72);
    let p=cubic(guides.map(g=>cubic(g,sample)),u);
    const top=smooth(130,219,p[1]);
    const separation=side*.54*(1-smooth(0,.067,t))*(1-smooth(.68,1.,u));
    const part=bell(u/.138)*bell(t/.156);
    p[2]+=7.45*part;
    p[1]+=1.35*part;
    p[0]+=separation+side*(mass*(1-top)+2.73*sin(2.14*wind+roll*1.24)*fall)*(1-smooth(.87,1,u));
    p[1]+=mass*top+(.97*loft+(-9.-11.*sin(1.36*roll)))*smooth(.87,1.,t)*(1-smooth(.892,1,u));
    p[2]+=mass*cos(u*PI)+fall*(2.9*sin(1.83*wind+roll*1.75)+edge*loft);
    // The longest tresses are at the center back. Curl the tips into
    // small shifting groups around the shoulder instead of a straight hem.
    const outer=1.-smooth(.831,1.,u);
    p[0]+=outer*shoulder*(5.4*sin(20.*u+2.7*t+side)+3.63*sin(61.74*u+6.*t+side));
    p[2]+=outer*shoulder*(5.8*cos(17.*u+5.64*t+2.*side)+3.22*cos(71.*u+3.5*side));
    p[1]+=smooth(.716,.998,t)*(.73+sin(65.*u+side)*2.14+3.9*parcel+outer*(28.*bell((u-.49)/.27)+9.83*wave));
    return p.map(c=>c*.001);
  }
  function tuft(side,u,t){
    const p=raw(side,u,t);
    const along=unit(minus(raw(side,u,t+.004),raw(side,u,t-.004)));
    const across=unit(minus(raw(side,u+.003,t),raw(side,u-.003,t)));
    let n=unit(cross(across,along));
    const center=[0,.116,-.079*(1-smooth(-.054,.04,p[1]))];
    const q=minus(p,center);
    if(p[1]<.114)q[1]=0;
    if(dot(n,q)<0)n=n.map(c=>-c);
    if(t<.039)n=unit(add(unit(q),n,smooth(.0,.039,t)));
    return {p,n,along,across};
  }
  // Separate outer and turned-under layers give the cut thickness
  // around the ears. Use longitudinal UVs for anisotropic lighting.
  for(const side of [-1,1]) {
    function point(u,t,inner){
      let {p,n,along}=tuft(side,u,t);
      if(inner){
        let d=.005+smooth(.33,.491,t)*.011;
        d*=.24+.76*smooth(.0,.081,u)*(1-smooth(.91,1.,t));
        p=add(p,n,-d);
        n=n.map(v=>-v);
      }
      base.append(p,n,(side*(1-u))*.5,t,3,inner?.17:.72,along);
    }
    const N=113,M=34;
    for(const inner of [false,true]){
      const n=inner?44:N,m=inner?21:M;
      for(let a=0;a<=n;a++)for(let b=0;b<=m;b++){
        point(a/n,b/m,inner);
        const i=base.count()-1;
        if(a&&b)base.index.push(i-m-2,i-1,i,i-m-2,i,i-m-1);
      }
    }
    // Short, finer growth turns away from the part. Stagger the roots
    // on the brow to keep the foreground strands soft in profile.
    for(let i=0;i<110;i++){
      const x=rand(),width=.000089+rand()*.000226;
      const curl=rand()*.00215,root=rand()*.019,finish=.066+.16*rand();
      for(let j=0;j<=9;j++){
        let t=j/9,v=(i/110)*.254-.018+finish*t;
        let {p,n,along,across}=tuft(side,root+.013*t*t,clamp(v));
        let pt=add(p,across,-.0004-.0042*x*sin(2.39*t+1.27));
        pt[1]-=.0024*x*(1.-t);
        pt[2]+=sin(PI*t)*curl-.0009;
        const k=groom.count();
        let a=unit(add(across,n,(x-.5)*.9));
        for(let h of [-1,1])groom.append(add(pt,a,h*width*(1.-.81*t)),n,.5+h*.5,t,8,.22+.72*x,along);
        if(j)groom.index.push(k-2,k-1,k,k-1,k+1,k);
      }
    }
    // Separate, tapered layers at the tips. Carry the same longitudinal
    // pattern all the way across the hem, even at the medium detail level.
    for(let i=0;i<65;i++){
      const u=.009+.982*(i+.32*rand())/65;
      const start=.65+rand()*.127, strand=rand();
      const lift=.001+.006*rand(), reach=.004+rand()*.021;
      const width=.0024+.0034*rand(), off=(rand()-.5)*.027;
      for(let j=0;j<=9;j++){
        let t=j*.1111111111, down=mix(start,1.,t);
        let {p,n,along,across}=tuft(side,clamp(u+.022*t*cos(strand*4)),down);
        p=add(p,n,lift*sin(t*PI*.83)-.0032*(1.-t));
        p[0]+=off*t*t;
        p[1]-=reach*t**2;
        p[2]+=.0056*sin(t*8.12+u*23.);
        let reach_x=width*(1.-.977*t*t);
        let k=base.count();
        for(let s of [-1,1]){
          let col=(side*(1.-u-s*reach_x*2.68))*.5;
          base.append(add(p,across,s*reach_x),n,col,down,3,.3+.53*strand,along);
        }
        if(j)base.index.push(k-2,k-1,k,k-1,k+1,k);
      }
    }
    // Loose wisps by the temples. The shorter underside curves in
    // towards the cheek while the bulk of the hair goes behind the neck.
    for(let k=0;k<42;k++){
      const offset=.012*rand(), a=rand(),start=.19*rand()+.06;
      const run=.29+.372*rand(), phase=rand()*tau;
      const width=.000136+.000304*rand();
      for(let j=0;j<=18;j++){
        let t=j/18;
        const {p,n,along,across}=tuft(side,offset,start+run*t);
        const inward=(.001+.0096*a)*sin(PI*t*.76);
        const v=add(add(p,across,-inward),n,-.0016+.0011*sin(phase+t*4.11));
        v[0]+=side*(.00213*sin(phase+t*4.02)-.0043*t);
        v[2]+=.0077*sin(PI*t*.81);
        let i=groom.count();
        for(let sign of [-1,1])groom.append(add(v,across,width*sign*(1.-.94*t*t)),n,sign*.5+.5,t,8,a,along);
        if(j)groom.index.push(i-2,i-1,i,i-1,i+1,i);
      }
    }
    // Strands follow the surface, with independent lift and taper.
    for(let k=0;k<763;k++){
      const edge=k<137;
      const u=rand()**(edge?2.2:1.)*(edge?.23:1.);
      const fine=rand()<.613;
      const tint=.5*rand()+.5*(sin(32.7*u+1.24*cos(u*9.13))*.5+.5);
      const root=rand()*.883, w=fine?.0001+.00019*rand():.000451+.000672*rand();
      const start=edge?.015+.377*rand():root;
      const end=min(1.,start+.15+rand()*(edge?.68:.48));
      const air=.001+.004*rand()+(edge?.0021:.00069);
      const drift=(rand()-.5)*.046;
      const angle=(rand()-.5)*1.37;
      const slices=15;
      for(let j=0;j<=slices;j++){
        let t=j/slices;
        const v=mix(start,end,t), a=clamp(u+drift*t+sin(u*13.+t*3.41)*.0081);
        let {p,n,along,across}=tuft(side,a,v);
        let rise=-.0011+air*sin(PI*t*(end==1?.67:1.));
        if(edge) p=add(p,across,-.007*sin(t*PI));
        p=add(p,n,rise);
        if(end===1)p[1]-=(.005+.008*angle)*t*t;
        const width=w*(1.-.918*t*t);
        const lateral=unit(add(cross(along,n),n,angle+.137*cos(t*9.)));
        const i=groom.count();
        for(const sign of [-1,1])groom.append(add(p,lateral,width*sign),n,sign*.5+.5,t,8,tint,along);
        if(j)groom.index.push(i-2,i-1,i,i-1,i+1,i);
      }
    }
  }
};
