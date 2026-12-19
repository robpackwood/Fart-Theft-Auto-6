// Street haircuts. Bake the silhouette on the actor's skull, then trace
// ribbons along it. All dimensions are metres. The close mesh is disposable
// at distance, so shape, flow and the main density belong on the head.
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const {sin,cos,PI,min,max,abs,exp,hypot,atan2,sqrt,floor}=Math;
const {cross,dot,minus,add,unit,smooth,shell,radial,direction}=require('./scalp.cjs');
const src = path.resolve(__dirname,'../../.build-tools/portraits');
const dir = path.join(src,'haircuts');
fs.mkdirSync(dir,{recursive:true});
const tau=2*PI;
const gauss=u=>exp(-u*u);
const mix=(a,b,w)=>a+(b-a)*w;
const wave=(a,b)=>.47*sin(a)+.23*cos(2.23*a+.85*sin(b))+.3*sin(b);
const group=['driver','clerk','sailor','mayor','reporter','dancer','baker','coach','porter','bartender','singer'];
const beards=['driver','clerk','sailor','porter','bartender'];

function surface(label,head){
  const folder=head?path.join(src,'performance'):src;
  function data(field,Type=Float32Array){
    const buf=fs.readFileSync(path.join(folder,label+'.'+field));
    return new Type(buf.buffer,buf.byteOffset,buf.length/4);
  }
  const v=data('vertices'),ids=data('elements',Int32Array);
  const ch=[0,1,2].map(i=>data('channel'+i));
  const verts=[],index=[],channels=[[],[],[]],newID=[];
  function append(point,n,u,w,id,tone,tangent=[0,0,0]){
    verts.push(...point,...n,u,w,id,tone);
    channels[0].push(...tangent,1);
    channels[1].push(0,0,0,0);
    channels[2].push(0,0,0,0);
  }
  for(let i=0;i<v.length;i+=10){
    const j=i/10,part=v[i+8];
    if(part===7 || (part===6 && !label.startsWith('porter') && !label.startsWith('bartender')) || part===3 || part===8)continue;
    newID[j]=verts.length/10;
    verts.push(...v.subarray(i,i+10));
    for(let k=0;k<3;k++)channels[k].push(...ch[k].subarray(j*4,j*4+4));
  }
  for(let i of ids)if(newID[i]!==undefined)index.push(newID[i]);
  function save(){
    if(!verts.every(Number.isFinite)||index.length%3!==0||
       channels.some(c=>c.length*10!==verts.length*4||!c.every(Number.isFinite)))throw Error(label);
    const write=(suffix,a)=>fs.writeFileSync(path.join(dir,label+'.'+suffix),Buffer.from(a.buffer));
    write('vertices',new Float32Array(verts));
    write('elements',new Int32Array(index));
    channels.forEach((c,i)=>write('channel'+i,new Float32Array(c)));
  }
  return {verts,append,index,channels,count:()=>verts.length/10,save,sample:head?shell(v,ids,.016):null};
}

function cut(label){
  const base=surface(label,true),groom=surface(label+'_groom',false);
  if(label==='singer'){
    require('./long_hair.cjs')(base,groom);
    base.save();
    groom.save();
    console.log(label,base.count(),'including shoulder-length hair,',groom.count(),'in groom');
    return;
  }
  if(beards.includes(label)){
    require('./whiskers.cjs')(base,groom);
    if(label==='porter'||label==='bartender'){
      groom.save();
      console.log(label,groom.count(),'in groom');
      return;
    }
  }
  const tied=label==='baker'||label==='coach';
  const round=label==='dancer',coil=label==='driver';
  const pix=label==='mayor',re=label==='reporter',wavecut=label==='sailor';
  const fringe=pix||re||wavecut;
  const handed=re||wavecut?-1:1;
  let seed=2001+group.indexOf(label)*199;
  const rand=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296};
  // The arc over the ear joins a lower point just forward of the helix.
  // The fringe has a longer diagonal on the side opposite the part.
  function edge(a){
    const angle=abs(a),front=1-smooth(.72,1.27,angle);
    const burn=gauss((angle-1.18)/.158);
    const side=.067-(tied?.083:.102)*burn+.019*sin(9*a+.56);
    const nape=-.702+.089*cos(3*a)+.022*sin(11*a);
    let top=.56-.085*smooth(.36,.84,angle)+.016*sin(7*a+.7);
    if(coil)top+=.029;
    if(tied)top-=.021*gauss(a/.19);
    if(round)top-=.028;
    if(fringe){
      top-=.096;
      top-=(pix?.222:re?.316:.123)*gauss((handed*a+.26)/.51);
      top+=.048*sin(5*a+.72);
    }
    let rim=mix(nape,mix(side,top,front),1-smooth(1.66,2.53,angle));
    return rim+.013*wave(38*a+1,98*a);
  }
  // Store signed distance to this very same arc on the skin. Never
  // expose a different haircut under the short side of a part.
  for(let v=base.verts,i=0;i<v.length;i+=10){
    if(v[i+8]!==0)continue;
    const x=v[i]/.08,z=(v[i+2]-.007)/.103,y=(v[i+1]-.127)/.106;
    const phi=atan2(y,hypot(x,z)),theta=atan2(x,z);
    v[i+9]=.1*(phi-edge(theta));
  }
  const across=round?110:96, height=round?34:30;
  // Columns follow the natural direction of combing. The signed arc
  // parameter remains continuous across the seam at the nape.
  function angle(a,t){
    const front=1-smooth(.11,1.73,abs(a));
    const roll=tied?.061:fringe?(re?.82:pix?.932:.465):.471;
    const bend=sin(t*PI*.875)*front;
    const crown=.8*sin(PI*t)*sin(a);
    return a+handed*roll*bend+.18*crown+.047*sin(7*a+5*t)*sin(PI*t);
  }
  const shellGrid=[];
  function slot(col,row){
    return shellGrid[row*across+((col%across)+across)%across];
  }
  for(let j=0;j<=height;j++)for(let i=0;i<across;i++){
    const a=(i/across-.5)*tau, t=j/height;
    const theta=angle(a,t), rim=edge(a), lat=mix(rim,PI/2,t);
    const len=(lat-rim)*.098;
    const d=direction(theta,lat);
    const contact=base.sample(d);
    if(!contact)throw Error([label,i,j,'missing scalp intersection']);
    let [x,y,z]=contact;
    const n=radial(contact);
    const crown=smooth(.119,.205,y);
    const fall=(1-smooth(.02,.157,y));
    // Exclude the tips of the ears and the overhang above the neck.
    const radius=round?.073:.077;
    const clip=radius+.005*crown-.017*fall;
    x=max(-clip,min(clip,x));
    const volume=tied?.008:round?.027:coil?.0058:fringe?(re?.016:.019):.011;
    const fullness=round?.73+.27*crown:.28+.72*crown;
    const length=round?.049:fringe?.025:.031;
    const part=fringe?gauss((a-.609*handed)/.094):0;
    const noise=wave(21*a+4*sin(5*t),53*a+.04*sin(221*y))*(1-smooth(.61,.99,t));
    let lift=volume*fullness;
    lift+=round?.0057*wave(446*x+93*y,327*z-162*y):(.00114+.0019*crown)*noise;
    lift-=part*.006*smooth(.04,.31,t)*(1-smooth(.49,.87,t));
    if(fringe)lift+=.012*gauss((a+.31*handed)/.72)*gauss((t-.25)/.32);
    const outer=smooth(-.001,length,len);
    const point=add([x,y,z],n,lift*outer-.0016*(1-outer));
    if(round)point[1]+=.0031*crown*outer;
    if(fringe){
      point[0]-=handed*.0084*crown*outer;
      point[1]-=.004*gauss((a+.07)/.83)*gauss((t-.071)/.06);
    }
    shellGrid.push({point,n,len,t});
  }
  // The grid is shared by the scalp and all projecting tips. Take
  // derivatives on both sides of the seam so the light wraps around.
  const start=base.count();
  for(let j=0;j<=height;j++)for(let i=0;i<=across;i++){
    const pt=slot(i,j);
    const along=unit(minus(slot(i,min(height,j+1)).point,slot(i,max(0,j-1)).point));
    const u=minus(slot(i+1,j).point,slot(i-1,j).point);
    let n=pt.n;
    if(j>0&&j<height)n=unit(add(n,unit(cross(u,along)),.783));
    pt.normal=n;
    base.append(pt.point,n,i/across,j/height,3,pt.len,along);
    if(j&&i){
      const b=start+j*(across+1)+i;
      base.index.push(b-across-2,b-1,b-across-1);
      if(j<height)base.index.push(b-1,b,b-across-1);
    }
  }
  function trace(u,v){
    const x=u*across,y=min(height-.0001,max(0,v*height));
    const i=floor(x),j=floor(y);
    const f=x-i,g=y-j;
    const a=slot(i,j),b=slot(i+1,j),c=slot(i,j+1),d=slot(i+1,j+1);
    const bilinear=key=>a[key].map((x,k)=>mix(mix(x,b[key][k],f),mix(c[key][k],d[key][k],f),g));
    const point=bilinear('point'),n=unit(bilinear('normal'));
    if(v<0){
      const delta=unit(minus(c.point,a.point));
      for(let k=0;k<3;k++)point[k]+=delta[k]*.084*v;
    }
    return {point,n};
  }
  function stroke(points,width,pigment,id){
    let k=groom.count();
    for(let j=0;j<points.length;j++){
      const {p,n}=points[j],t=j/(points.length-1);
      const along=unit(minus(points[min(points.length-1,j+1)].p,points[max(0,j-1)].p));
      const side=unit(cross(along,n));
      const across=unit(add(side,n,.63*sin(pigment*9+4*t)));
      const w=width*(.061+.939*(1-t)**.68);
      for(let s=0;s<=1;s++){
        groom.append(add(p,across,w*(s*2-1)),unit(add(n,side,(.5-s)*.52)),s,t,id,pigment,along);
      }
      if(j)groom.index.push(k-2,k-1,k,k-1,k+1,k);
      k+=2;
    }
  }
  if(round||coil){
    // Small groups of spirals, with each revolution changing radius.
    const count=round?2310:1612;
    for(let i=0;i<count;i++){
      const t=.031+.942*(1-sqrt(rand()));
      const u=rand(),{point,n}=trace(u,t);
      const axis=unit(cross(n,[.41,-.083,.82]));
      const side=unit(cross(axis,n));
      const r=(.0011+.0028*rand())*(round?1.14:.64);
      const loft=(.0036+.0052*rand())*(round?1:.63);
      const turn=(rand()>.46?1:-1)*(.93+.52*rand());
      const phase=rand()*tau,points=[];
      for(let j=0;j<9;j++){
        const k=j/8,theta=phase+turn*tau*k;
        const ring=add(add([0,0,0],axis,sin(theta)),side,cos(theta));
        const h=(loft*sin(k*2.44)-.0016)+.0013*sin(theta+.6);
        const p=add(add(point,n,h),ring,r*(1.3-.59*k));
        points.push({p,n:unit(add(n,ring,.66))});
      }
      stroke(points,.00023+.00085*rand(),rand(),8);
    }
  }else{
    // Longer strokes run from scalp to tip with a lower fringe and
    // shorter tufts through the crown. Vary width independently of hue.
    for(let i=0;i<1580;i++){
      const u=rand(),edge=i<688, fine=rand()<.57;
      const length=.096+.312*rand();
      const end=edge?.213*rand()-(tied?.053:.094):.086+.734*rand();
      const begin=min(.993,end+length);
      const sway=.021*(rand()-.5),drag=(.64+rand())*handed;
      const loft=(.0027+.0041*rand())*(fringe?1.17:.76);
      const points=[];
      for(let j=0;j<=7;j++){
        const t=j/7,v=mix(begin,end,t);
        const curve=u+sway*t+.0037*sin(t*4.+u*70.)-.006*drag*t*t;
        const {point,n}=trace(curve,v);
        const lift=-.0016+loft*sin(PI*t*(edge?.66:.91));
        points.push({p:add(point,n,lift),n});
      }
      stroke(points,fine?.00017+.00026*rand():.00039+.00076*rand(),rand(),8);
    }
  }
  function ponytail(){
    // A swept knot on the back of the head, an elliptical elastic and
    // tapered loose locks. Sample the actual back of this actor's head.
    const anchor=base.sample(direction(PI,.27));
    const full=label==='coach';
    const length=full?.254:.213;
    const top=anchor[1],back=anchor[2]+.011;
    const axis=t=>{
      const whip=1-exp(-6.35*t);
      return [.0039*sin(6.1*t)*t,top+.0114*whip-length*t*t*(1.67-.67*t),back-.071*whip-.011*sin(PI*.91*t)];
    };
    const twist=t=>.24*t+.19*sin(4.*t);
    function location(angle,t,depth,hem=0){
      const c=axis(t);
      const d=unit(minus(axis(t+.002),axis(t-.002)));
      const out=unit(cross(d,[1,0,0]));
      const a=angle+twist(t);
      const fall=smooth(.63,1,t);
      const grooves=.051*sin(14*angle+1.2*sin(t*3.21))+.061*cos(27*angle+t);
      const r=mix(.019,full?.0371:.0306,smooth(.068,.41,t))*(1-.536*fall);
      const size=r*(1+grooves)+depth;
      const n=unit([cos(a),sin(a)*out[1],sin(a)*out[2]]);
      const p=add(c,n,size);
      p[1]-=fall*(.017*sin(9*angle)+.0071*sin(21*angle)+hem);
      return {p,n};
    }
    const slices=48, rows=31;
    let start=base.count();
    for(let j=0;j<=rows;j++)for(let i=0;i<=slices;i++){
      const t=j/rows,a=i/slices*tau;
      const {p,n}=location(a,t,0);
      const tangent=unit(minus(location(a,t+.003,0).p,location(a,t-.003,0).p));
      if(j===rows){
        const c=axis(t);
        p[0]=mix(c[0],p[0],.13);
        p[2]=mix(c[2],p[2],.13);
      }
      base.append(p,n,i/slices,t,3,.049,tangent);
      if(i&&j){
        let b=start+j*(slices+1)+i;
        base.index.push(b-slices-2,b-1,b-slices-1,b-1,b,b-slices-1);
      }
    }
    start=base.count();
    const band=[[.041,.016],[.045,.0232],[.05,.0248],[.057,.0252],[.068,.0253],[.075,.0248],[.08,.017]];
    for(let j=0;j<band.length;j++)for(let i=0;i<=slices;i++){
      const a=tau*i/slices,[t,r]=band[j],c=axis(t);
      const {n}=location(a,t,0);
      base.append(add(c,n,r),n,i/slices,j/(band.length-1),10,0);
      if(i&&j){
        let b=start+j*(slices+1)+i;
        base.index.push(b-slices-2,b-1,b-slices-1,b-1,b,b-slices-1);
      }
    }
    for(let i=0;i<660;i++){
      const angle=tau*rand(), start=.058+.32*rand(), end=.83+.19*rand();
      const arc=(rand()-.5)*.69, loose=.001+.0071*rand();
      const hem=rand()*.023-.006;
      const points=[];
      for(let j=0;j<11;j++){
        const t=j/10;
        const bend=-.0022+loose*sin(PI*t*.87)+.0021*sin(t*14.+angle);
        points.push(location(angle+arc*t,mix(start,end,t),bend,hem));
      }
      stroke(points,.00014+.00086*rand(),rand(),8);
    }
    // Fine hairs at the temples break the line where the hair is pulled taut.
    for(const side of [-1,1])for(let k=0;k<27;k++){
      const u=.5+side*(.155+.021*rand());
      const q=trace(u,.024+.033*rand());
      const length=.016+.024*rand(), points=[];
      for(let j=0;j<=9;j++){
        const t=j/9;
        const p=add(q.point,[side*(.0038+.0016*cos(5*t+k)),-length,.0019],t);
        points.push({p,n:q.n});
      }
      stroke(points,.000139+.000225*rand(),rand(),8);
    }
  }
  if(tied)ponytail();
  base.save();
  groom.save();
  console.log(label,base.count()-start,'on scalp,',groom.count(),'in groom');
}
for(const id of (process.argv.length>2?process.argv.slice(2):group))cut(id);
