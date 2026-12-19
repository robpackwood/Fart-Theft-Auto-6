// Adaptive high detail for the players and the street cast. Operate on the final
// posed surface in metres, before Godot generates the distance meshes.
'use strict';
const fs=require('node:fs');
const path=require('node:path');
const {smooth}=require('./topology.cjs');
const raw=path.resolve(__dirname,'../../.build-tools/portraits');
const out=path.join(raw,'detail');
const {abs,min,max,hypot,round}=Math;
const axes=[0,1,2];
const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2];
const unit=a=>{const n=hypot(...a)||1;return a.map(x=>x/n)};
const key=(a,b)=>min(a,b)*1048576+max(a,b);

function build(label){
  const player=label==='finger'||label==='singer';
  const fitted=fs.existsSync(path.join(raw,'haircuts',label+'.vertices'));
  const source=path.join(raw,fitted?'haircuts':'performance',label+'.');
  const read=(field,type=Float32Array)=>{
    const b=fs.readFileSync(source+field);
    return Array.from(new type(b.buffer,b.byteOffset,b.length/4));
  };
  const v=read('vertices'),channels=axes.map(i=>read('channel'+i));
  let faces=read('elements',Int32Array);
  const original=v.length/10;
  const skin=id=>v[10*id+8]===0;
  // Treat matching positions at texture boundaries as one control point.
  // UVs and each of the three animation channels keep their original indices.
  const welded=new Map(),ids=[];
  for(let i=0;i<original;i++){
    if(!skin(i))continue;
    const p=v.slice(10*i,10*i+3);
    const key=p.map(x=>round(x*1e7)).join(',');
    if(!welded.has(key)){
      const [x,y,z]=p.map(x=>x*1000);
      const a=abs(x);
      const side=smooth(23,47,a);
      const chin=1-smooth(12,34,y);
      const cheeks=side*(1-smooth(81,107,y));
      const crown=smooth(136,174,y);
      const back=1-smooth(-16,28,z);
      const ear=smooth(68,76,a)*smooth(43,66,y)*(1-smooth(115,141,y))*(1-smooth(16,39,abs(z)));
      const mask=max(chin,cheeks,crown*.42,back*.72)*(1-ear)*smooth(-87,-40,y);
      welded.set(key,{p,start:p,n:v.slice(10*i+3,10*i+6),mask,ring:new Set()});
    }
    ids[i]=welded.get(key);
  }
  for(let i=0;i<faces.length;i+=3){
    if(!skin(faces[i]))continue;
    for(let j=0;j<3;j++){
      const a=ids[faces[i+j]],b=ids[faces[i+(j+1)%3]];
      if(a!==b){a.ring.add(b);b.ring.add(a)}
    }
  }
  // Relax tight changes in curvature on the cheek and jaw. Project the
  // correction onto the normal so unevenly spaced loops cannot pull the
  // lip line, lids or the borders of an atlas island sideways.
  const active=[...welded.values()].filter(a=>a.mask>0 && a.ring.size>=4);
  for(let pass=0;pass<8;pass++){
    for(const a of active){
      const avg=[0,0,0],n=[0,0,0];
      let scale=0;
      for(const b of a.ring){
        const d=axes.map(k=>b.p[k]-a.p[k]);
        const w=1/max(.0015,hypot(...d));
        for(const k of axes){
          avg[k]+=w*d[k];
          n[k]+=w*b.n[k];
        }
        scale+=w;
      }
      const t=dot(avg,a.n)/scale*.53*a.mask;
      const step=dot(a.n,axes.map(k=>a.p[k]-a.start[k]));
      const delta=max(-.0021-step,min(.0021-step,t));
      a.q=axes.map(k=>a.p[k]+a.n[k]*delta);
      a.m=unit(axes.map(k=>a.n[k]+.54*a.mask*(n[k]/scale-a.n[k])));
    }
    for(const a of active){a.p=a.q;a.n=a.m}
  }
  ids.forEach(({p,n},i)=>{
    for(let k=0;k<3;k++){v[10*i+k]=p[k];v[10*i+3+k]=n[k]}
  });
  // Use endpoint tangent planes to interpolate a curved edge. Split an
  // edge once per pass for all adjacent triangles, including transition
  // triangles with only one or two refined edges. No T junctions.
  const start=faces.length/3;
  for(let pass=0;pass<3;pass++){
    const splits=new Map(),next=[];
    function half(a,b){
      const id=key(a,b);
      if(splits.has(id))return splits.get(id);
      const i=10*a,j=10*b;
      const d=axes.map(k=>v[j+k]-v[i+k]);
      const x=abs(v[i]+v[j])*500,y=(v[i+1]+v[j+1])*500,z=(v[i+2]+v[j+2])*500;
      const lo=max(1-smooth(-18,10,y),1-smooth(-65,26,z),smooth(154,217,y));
      const fine=smooth(16,54,x)*(1-smooth(78,141,y));
      // The cast retains the existing eyes, lashes and expression loops.
      // Spend its smaller budget around the visible cheek and jaw.
      const limit=player?2.88+lo*2.03-.49*fine:4.72+lo*5.51-1.18*fine;
      if(1000*hypot(...d)<=limit){splits.set(id,-1);return -1}
      const na=v.slice(i+3,i+6),nb=v.slice(j+3,j+6);
      const weight=.125*smooth(-.05,.85,dot(na,nb));
      const da=dot(d,na)*weight,db=dot(d,nb)*weight;
      const mid=v.length/10;
      for(const k of axes)v.push((v[i+k]+v[j+k])*.5+nb[k]*db-na[k]*da);
      v.push(...unit(axes.map(k=>na[k]+nb[k])));
      for(let k=6;k<10;k++)v.push((v[i+k]+v[j+k])*.5);
      for(const ch of channels)for(let k=0;k<4;k++)ch.push((ch[4*a+k]+ch[4*b+k])*.5);
      splits.set(id,mid);
      return mid;
    }
    for(let i=0;i<faces.length;i+=3){
      const a=faces[i],b=faces[i+1],c=faces[i+2];
      if(!skin(a)){next.push(a,b,c);continue}
      const d=half(a,b),e=half(b,c),f=half(c,a);
      switch((d>=0?1:0)+(e>=0?2:0)+(f>=0?4:0)){
        case 0:next.push(a,b,c);break;
        case 1:next.push(a,d,c,d,b,c);break;
        case 2:next.push(b,e,a,e,c,a);break;
        case 4:next.push(c,f,b,f,a,b);break;
        case 3:next.push(b,e,d,d,e,c,c,a,d);break;
        case 6:next.push(c,f,e,e,f,a,a,b,e);break;
        case 5:next.push(a,d,f,f,d,b,b,c,f);break;
        case 7:next.push(a,d,f,b,e,d,c,f,e,d,e,f);break;
      }
    }
    faces=next;
  }
  if(v.length%10 || faces.length%3 || !v.every(Number.isFinite) ||
     channels.some(ch=>ch.length!==v.length*.4||!ch.every(Number.isFinite)) ||
     !faces.every(i=>Number.isInteger(i)&&i>=0&&i<v.length/10))throw Error('Invalid surface '+label);
  fs.mkdirSync(out,{recursive:true});
  const save=(field,array)=>fs.writeFileSync(path.join(out,label+'.'+field),Buffer.from(array.buffer));
  save('vertices',new Float32Array(v));
  save('elements',new Int32Array(faces));
  channels.forEach((ch,i)=>save('channel'+i,new Float32Array(ch)));
  console.log(label,'vertices',original,'to',v.length/10,'triangles',start,'to',faces.length/3);
}
const cast=Object.keys(JSON.parse(fs.readFileSync(path.join(raw,'data.json'),'utf8')).cast);
for(const name of process.argv.includes('--cast')?cast.filter(k=>k!=='singer'):['finger','singer'])build(name);
