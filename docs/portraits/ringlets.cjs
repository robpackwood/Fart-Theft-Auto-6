// A seamless tile of overlapping coils. The near mesh carries the
// individual loose spirals. This supplies coverage even at lower LODs.
'use strict';
const fs=require('node:fs'), path=require('node:path');
const {PI,sin,cos,max,min,round,hypot,floor}=Math;
const n=512,mask=n-1;
const tex=new Float32Array(n*n);
const color=new Float32Array(n*n);
const volume=new Float32Array(n*n);
const id=(x,y)=>(x&mask)+(y&mask)*n;
const tau=PI*2;
let state=170390;
const rand=()=>{state=(Math.imul(1664525,state)+1013904223)>>>0;return state/4294967296};
const clamp=v=>max(0,min(1,v));
function curve(x,y,r,z,ink){
  const row=round(y),col=round(x);
  for(let j=-3;j<=3;j++)for(let i=-3;i<=3;i++){
    const a=col+i,b=row+j;
    const t=clamp(1-((x-a)**2+(y-b)**2)/(r*r));
    const k=id(a,b);
    const value=z*t**.54;
    if(value>tex[k]){
      tex[k]=value;
      color[k]=ink;
    }
  }
}
for(let i=0;i<510;i++){
  const x=rand()*n,y=rand()*n;
  const radius=7+rand()*25;
  const density=.16+.72*rand();
  const turn=(rand()>.5?-1:1)*(.65+rand()*.66);
  const drift=rand()*tau,phase=rand()*tau;
  const count=6+floor(15*rand());
  const ink=.17+rand()*.61;
  for(let a=-42;a<=42;a++)for(let b=-42;b<=42;b++){
    const k=id(floor(x)+a,floor(y)+b);
    const h=clamp(1-(a*a+b*b)/((radius+10)**2));
    volume[k]=max(volume[k],h*(density+.12));
  }
  for(let j=0;j<count;j++){
    const r=radius+.5*(j-count*.5)+4*(rand()-.5),wind=phase+.63*rand();
    const z=density*(.36+rand()*.84);
    const width=.73+1.42*rand();
    const hue=clamp(ink+.37*(rand()-.4));
    for(let k=0;k<214;k++){
      const t=k/213,angle=wind+tau*turn*t;
      const radius=r*(.81+.32*sin(angle*1.93+phase)+.043*cos(angle*4.));
      curve(x+cos(angle)*radius+cos(drift)*t*15,y+sin(angle)*radius+sin(drift)*t*15,
            width*(.78+.24*sin(t*PI)),z*(.63+.36*sin(t*PI)),hue);
    }
  }
}
const pixels=new Uint8Array(n*n*4);
for(let j=0;j<n;j++)for(let i=0;i<n;i++){
  const k=id(i,j);
  const dx=tex[id(i+1,j)]-tex[id(i-1,j)];
  const dy=tex[id(i,j+1)]-tex[id(i,j-1)];
  pixels[4*k]=round(255*clamp(.16+.71*tex[k]+.21*volume[k]));
  pixels[4*k+1]=round(255*clamp(.5+.64*dx));
  pixels[4*k+2]=round(255*clamp(.5+.64*dy));
  pixels[4*k+3]=round(255*clamp(.18+.57*color[k]+.29*volume[k]));
}
fs.writeFileSync(path.resolve(__dirname,'../../.build-tools/portraits/ringlets.bin'),pixels);
