// Short side-part. Reproject each point of a guide onto the sculpt before
// adding loft. A strand can cross the crown without leaving the scalp.
// The close mesh has no run-time CPU skinning and no separate material.
'use strict';
const {sin,min,max,abs,PI}=Math;
const {cross,minus,add,unit,smooth,shell,radial,direction}=require('./scalp.cjs');

function hairline([x,y,z]){
  const arch=.189+.002*sin(92*x+.4)+.0009*Math.cos(275*x);
  const corner=smooth(.034,.081,abs(x));
  const recede=arch+.009*smooth(.012,.043,abs(x))-.044*corner;
  return y-(.121+(recede-.121)*smooth(.032,.066,z));
}

module.exports=function cut(vertices,indices,brows,browIndices,channels){
  const sample=shell(vertices,indices);
  const out=[],faces=[],morph=[[],[],[]],ids=[];
  for(let k=0;k<brows.length;k+=10){
    if(brows[k+8]===6)continue;
    const i=k/10;
    ids[i]=out.length/10;
    out.push(...brows.subarray(k,k+10));
    channels.forEach((a,j)=>morph[j].push(...a.subarray(i*4,i*4+4)));
  }
  for(const i of browIndices)if(ids[i]!==undefined)faces.push(ids[i]);
  let seed=51907;
  function rnd(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
  function ribbon(angles,width,loft,hue,twist,loose){
    const line=[],normal=[];
    for(let j=0;j<angles.length;j++){
      const [a,b]=angles[j],foot=sample(direction(a,b));
      if(!foot || hairline(foot)<-.0038)return;
      const t=j/(angles.length-1),n=radial(foot);
      // Settle the broad ends into the cut. Only a few individual hairs
      // lift free. Reduce loft at the apex where the cap sits lowest.
      const dome=smooth(.214,.232,foot[1]);
      let rise=-.00032+loft*sin(PI*t*(loose?.91:1.015))*(1-.23*dome);
      if(loose)rise+=.0014*t*t;
      line.push(add(foot,n,rise));
      normal.push(n);
    }
    const start=out.length/10;
    for(let j=0;j<line.length;j++){
      const t=j/(line.length-1), n=normal[j];
      const tangent=unit(minus(line[min(j+1,line.length-1)],line[max(0,j-1)]));
      const across=unit(add(cross(tangent,n),n,twist+.27*sin(t*PI)));
      const up=unit(add(n,across,-.44*twist));
      const w=width*(.045+.955*(1-t)**.77);
      for(const side of [-1,1]){
        const p=add(line[j],across,w*side);
        out.push(...p,...up,(side+1)*.5,t,9,hue);
        morph[0].push(...tangent,1);
        morph[1].push(0,0,0,0);
        morph[2].push(0,0,0,0);
      }
      const i=start+j*2;
      if(j)faces.push(i-2,i-1,i,i-1,i+1,i);
    }
  }
  // Roots rise at the forehead before the long locks sweep to the right.
  // The shorter section rolls back above the left temple.
  for(let s=0;s<196;s++){
    const theta=-1.18+(s+.83*rnd())*2.36/196;
    let lo=.003,hi=1.21;
    for(let q=0;q<12;q++){
      const mid=(lo+hi)/2,p=sample(direction(theta,mid));
      if(p && hairline(p)>0)hi=mid; else lo=mid;
    }
    const sweep=theta<-.664?-1:1;
    const upper=smooth(-.71,-.41,theta)*(1-smooth(.35,1.04,theta));
    const curl=(.42+.184*rnd()+.715*upper)*sweep;
    const lift=.00252+.00127*rnd()+.0065*upper+.0018*smooth(.73,1.15,abs(theta));
    const roll=.231+.21*upper+.075*rnd();
    const tone=rnd();
    for(let i=0;i<11;i++){
      const hair=i>4, loose=i===10 && rnd()<.64;
      const a=theta+.032*(rnd()-.5);
      // Stagger the fine roots below the main locks. Broad roots sit
      // inside the scalp tint, so the hairline has no row of card edges.
      const b=lo+(hair?-.036+.091*rnd():.019+.123*rnd());
      const length=(.83+.29*rnd())*(loose?.81:1);
      const sway=.049*rnd()-.021;
      const angles=[];
      for(let j=0;j<=13;j++){
        const t=j/13;
        const rise=roll*length*sin(t*2.49)-t*t*(.22-.121*upper);
        const lateral=length*(curl*t**1.31+(.026*sin(t*6+tone*9)+sway)*t);
        angles.push([a+lateral,b+rise+.023*sin(t*5.65+theta*7.)*t]);
      }
      ribbon(angles,hair?.000068+.00012*rnd():.00031+.00037*rnd(),lift*(.77+.33*rnd()),
          .06+.52*tone+.4*rnd(),rnd()-.5,loose);
    }
  }
  // As the separation reaches back, the starting longitude shifts to
  // hold x near -44 mm. Finish each lock behind the previous one at the
  // far temple, avoiding a knot at the pole of the scalp projection.
  for(let lock=0;lock<87;lock++){
    const side=lock%5===0?-1:1;
    const depth=(lock+rnd())/87;
    const a=-.655-.27*depth-.615*depth*depth;
    const b=.612+.341*depth;
    const sweep=side<0?-.53-.55*rnd():1.45+.92*depth+.44*rnd();
    const lift=(side<0?.0031:.0058)+.00368*rnd(), tint=.07+.86*rnd();
    const rise=side<0?.098+.066*rnd():.407+.067*rnd()-.059*depth;
    for(let i=0;i<8;i++){
      const start=a+.048*(rnd()-.5), pitch=b+.045*(rnd()-.5);
      const angles=[];
      const flow=sweep*(.96+.08*rnd());
      const drop=side<0?.21:.11+.084*rnd();
      for(let j=0;j<=12;j++){
        const t=j/12;
        angles.push([start+flow*t**1.23,pitch+rise*sin(t*2.68)-drop*t*t+.019*t*sin(4.*t+a*7.)]);
      }
      ribbon(angles,i>4?.000145:.00069,lift*(.71+.37*rnd()),.76*tint+.24*rnd(),rnd()-.5,i===7 && lock%3===0);
    }
  }
  // Shorter, tightly tapered hairs comb down toward the ear.
  for(const side of [-1,1])for(let i=0;i<472;i++){
    const a=side*(.916+1.96*rnd()),b=.15+1.24*rnd();
    const l=(.14+.28*rnd())*min(1,b*2.38);
    const angles=[];
    for(let j=0;j<=6;j++){
      let t=j/6;
      angles.push([a+side*(.396*t-.076*t*t),b-l*t]);
    }
    ribbon(angles,.00016+.0004*rnd(),.00124+.00152*rnd(),rnd(),rnd()-.5,i%23===0);
  }
  return {vertices:new Float32Array(out),elements:new Int32Array(faces),
          channels:morph.map(a=>new Float32Array(a))};
};
