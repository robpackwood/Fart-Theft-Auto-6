// Gas City | Pull My Finger
// Run after cast.cjs, then import with principal.gd. Work in millimetres.
// Transform every expression through the same sculpt as the neutral face,
// including the lashes, beard roots, enamel and the separate close groom.
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const raw = path.resolve(__dirname, '../../.build-tools/portraits');
const file = name => path.join(raw, name);
const {min,max,abs,sign,sin,cos,hypot,exp} = Math;
function smooth(start, end, x) {
  let t = min(1,max(0,(x-start)/(end-start)));
  return t*t*(3-2*t);
}
const gauss = (x,y) => exp(-x*x-y*y);
const cross = ([a,b,c],[d,e,f]) => [b*f-c*e,c*d-a*f,a*e-b*d];
function sculpt([x,y,z], part) {
  let X=x,Y=y,Z=z;
  const ax=abs(x);
  const front=smooth(28,82,z);
  const lower=smooth(-31,15,y)*(1-smooth(58,103,y));
  const cheek=gauss((ax-43)/30,(y-65)/33)*front;
  const jaw=smooth(-23,8,y)*(1-smooth(43,91,y))*smooth(4,61,z);
  // Fill out the malar fat pads and soften the plane break at the jowl.
  X*=1+.049*lower+.054*cheek+.053*jaw+.036*gauss((y-129)/52,(z-23)/62);
  Z+=5.44*cheek+3*lower*smooth(-18,45,z);
  Y-=4.17*lower*smooth(35,61,ax)*smooth(-5,61,z);
  // Keep the rounded jaw but roll the chin into the throat earlier.
  const chin=gauss((y-5)/24,(z-68)/63);
  Y-=.48*chin;
  X*=1+.009*chin;
  Y-=.92*jaw;
  Z+=5.28*gauss((y+12)/15,(z-52)/26);
  Z-=2.31*chin;
  X-=sign(x)*7.3*smooth(73,96,ax)*(1-smooth(25,50,z));
  Z+=5.2*smooth(75,92,ax)*(1-smooth(32,66,z));
  const helix=smooth(76,88,ax)*smooth(95,123,y)*(1-smooth(125,140,y));
  X-=sign(x)*2.4*helix;
  Y-=3.1*helix;
  // Short philtrum with a nearly level mouth at rest. Let the smile
  // morph lift the corners instead of baking in a permanent smirk.
  const smile=gauss(x/33,(y-41)/16)*smooth(58,94,z);
  const bow=gauss(x/17,(y-45)/7)*front;
  const tip=gauss(x/18,(y-71)/22)*smooth(94,122,z);
  const mouth=gauss(x/55,(y-40)/20)*smooth(58,94,z);
  Y+=(6.93+1.35*smooth(4,31,ax)+.64*smooth(-28,28,x))*mouth;
  Y+=.41*gauss(x/21,(y-47)/5)*front;
  Y-=.13*gauss(x/16,(y-31)/6)*front;
  Z-=2.2*smile+1.45*bow+5.46*tip;
  X*=1-.052*smile+.047*tip-.022*cheek;
  // Roll gently through the transition above the ears.
  X+=sign(x)*1.6*gauss((ax-60)/14,(y-158)/31);
  Z+=2.37*gauss(x/27,(y-13)/11)*front;
  Z-=1.05*gauss(x/17,(y-21)/4)*front;
  Z+=1.27*gauss(x/13,(y-67)/7)*smooth(108,128,z);
  // Lift and flatten the arch, drawing the brow in at both ends.
  const brow=gauss((ax-32)/28,(y-125)/8)*front;
  Y+=brow*(.27+.93*smooth(-32,32,x));
  if (part==2) {
    Y+=.38*(125-y)+.66;
    Y-=1.18*gauss((ax-36)/13,(y-124)/9);
    Y-=.18*smooth(36,56,ax);
    X*=.991;
    Z-=.46;
  }
  if(part==0 || part==6) {
    // Replace the angular quiff with a rounded crown. Make the part
    // depress the actual surface while allowing flyaways above the shell.
    // Use a round sagittal arc from brow to occiput. The shell beneath
    // the hair sets skull volume only. The groom supplies the raised part.
    const blend=smooth(125,187,y);
    const xx=X,yy=Y-127,zz=Z+1;
    const arch=(abs(yy/104)**2.31+abs(zz/(zz>0?113:104))**2.31)**(1/2.31);
    const radius=(abs(xx/76.4)**2.45+arch**2.45)**(1/2.45);
    const scale=1+blend*(1/max(.35,radius)-1);
    X=xx*scale;
    Y=127+yy*scale;
    Z=-1+zz*scale;
    // Round the back of the head into the nape.
    Z-=3.6*gauss((Y-128)/50,(Z+92)/39);
    Z+=4.1*gauss((Y-183)/25,(Z-96)/32);
    X+=sign(x)*2.62*gauss((Y-168)/33,(ax-63)/17);
    Y+=4.56*gauss((Y-206)/26,(Z-66)/36)*smooth(166,205,Y);
  }
  // The chin has a rounded underside. Soften the outer mandibular
  // angle, keeping the upper cheek full. The mouth is shallower than
  // the lower lip and rises a little further on the right.
  const jowl=gauss((ax-57)/25,(y-15)/23)*smooth(-17,56,z);
  X-=sign(x)*1.16*jowl;
  X+=sign(x)*1.44*cheek;
  Y+=3.24*jowl-.63*chin;
  X-=.026*x*mouth;
  Y+=1.18*mouth+.71*gauss((ax-5)/3,(y-43)/6)*front;
  Z+=.527*gauss((ax-5)/7,(y-43)/8)*front;
  Z-=1.26*gauss((ax-31)/9,(y-44)/11)*front;
  const wing=gauss((ax-14)/6,(y-72)/9)*smooth(97,117,z);
  const point=gauss(x/14,(y-70)/11)*smooth(99,121,z);
  X+=.87*sign(x)*wing;
  Y+=.95*wing+1.09*point;
  Z+=.614*wing+.928*point;
  X+=.061*x*point;
  // Asymmetry of the cheekbone, the brow and the slight smile.
  Z+=1.11*smooth(-40,40,x)*cheek;
  X+=.571*point-.51*mouth;
  Y-=.53*smooth(15,41,x)*brow;
  // A lobule tucks inward under the thicker rim. Round the tip into
  // the underside of the nose and the hollow behind the angle of the jaw.
  const ear=smooth(73,84,abs(X))*smooth(48,64,Y)*(1-smooth(111,129,Y))*(1-smooth(15,31,abs(Z)));
  X+=sign(x)*(1.51*gauss((Y-89)/14,Z/38)-4.53*smooth(83,58,Y)-.67*smooth(100,121,Y))*ear;
  Y-=1.43*ear;
  Z+=(1.53-1.77*smooth(60,115,Y))*ear;
  Z-=2.14*smooth(120,134,Z)*gauss(X/15,(Y-71)/19);
  Y-=1.53*point;
  Z+=1.79*gauss(X/9,(Y-63)/4)*smooth(103,119,Z);
  Z+=1.31*gauss((ax-28)/16,(Y+3)/18)*front;
  Y+=.77*gauss((ax-40)/24,(Y-11)/16)*front;
  // Temple and cheek form one curve. Keep the jaw full beneath the
  // mouth, rolling the point of the chin back under the lip in profile.
  X*=1-.029*cheek-.019*lower;
  X+=sign(x)*1.56*gauss((ax-66)/15,(y-114)/19)*front;
  Z-=5.3*gauss((Y-2)/22,(Z-113)/56);
  Z-=.95*gauss((Y-22)/9,(Z-108)/27);
  Y-=1.4*gauss((Y+9)/18,(Z-80)/43);
  Z+=.85*gauss((ax-12)/18,(Y-36)/9)*front;
  Z+=1.9*gauss((ax-41)/19,(Y-30)/26)*front;
  Z+=3.6*gauss((Y+18)/14,(Z-76)/40);
  X+=sign(x)*1.89*gauss((ax-59)/21,(Y-32)/39)*front;
  X+=sign(x)*2.43*gauss((ax-39)/18,(Y-1)/23)*front;
  Y+=3.25*gauss((Y+6)/21,(Z-96)/43);
  Y+=(1.52*smooth(-19,27,x)+.81)*gauss((ax-24)/10,(Y-43)/10)*front;
  Y-=.9*gauss((Y-50)/4,(ax-8)/12)*front;
  // A round nasal tip, a shallow plane on the dorsum and a distinct
  // fold above the nostril instead of a single triangular wedge.
  const ridge=smooth(97,121,Z)*gauss(X/15,(Y-79)/22);
  const ala=gauss((abs(X)-15)/7,(Y-68)/10)*smooth(99,116,Z);
  Y+=1.1*ridge-.64*ala;
  Z+=1.05*gauss(X/10,(Y-76)/8)*smooth(102,124,Z)+1.6*ala;
  Z-=2.98*gauss(X/12,(Y-63)/7)*smooth(103,121,Z);
  X*=1-.064*ridge-.026*ala;
  Z+=1.57*gauss((Y-72)/15,X/9)*smooth(105,128,Z);
  // Carry the alae back onto the cheek instead of flattening the entire
  // nasal tip into a single plane. Retain a slight dip above each wing.
  const base=smooth(96,125,Z);
  const wingFold=gauss((abs(X)-12)/6,(Y-76)/12)*base;
  const nosePad=gauss(X/7,(Y-72)/8)*base;
  Z-=.62*nosePad+5.98*wingFold+3.8*ala;
  Y-=1.34*nosePad+1.68*ala;
  Y+=1.12*gauss((abs(X)-9)/4,(Y-67)/6)*base;
  Z-=1.8*gauss((abs(X)-9)/4,(Y-67)/4)*base;
  // A small change of slope under the cheek catches the key light as
  // the lips rise. Carry the crease into the smile, away from the nose.
  Z-=1.48*gauss((abs(X)-22+(Y-65)*.52)/5,(Y-63)/13)*front;
  // The outer corners meet sooner. Socket, lid margin and rooted lash
  // move as one, leaving the eye sphere free to turn behind them.
  if(part===0 || part===4) {
    const orbit=gauss((ax-32)/25,(y-112)/12)*smooth(67,90,z);
    const fold=smooth(114,120,y)*(1-smooth(120,128,y))*orbit;
    X-=(x-sign(x)*31.2)*.124*orbit;
    Y+=.86*orbit*smooth(29,44,ax)-.94*fold-.52*orbit*smooth(-8,-34,x);
    Z+=1.28*fold+1.3*orbit;
    Y+=.52*gauss((ax-31)/10,(y-108)/4)*orbit;
    Y+=.54*gauss((ax-31)/10,(y-115)/3)*orbit;
  }
  // With the pupils as a 62 mm baseline the cafe portrait has a
  // wider lip line and a fuller lower cheek than the original selfie.
  // Do not widen the tooth arch or the eye sockets.
  const facePlane=smooth(47,96,Z);
  const perioral=gauss((Y-45)/14,X/43)*facePlane;
  X*=1+.117*perioral;
  Y+=perioral*(.57+.48*smooth(8,29,ax));
  Y-=.47*gauss((Y-49)/3.5,(ax-7)/14)*facePlane;
  const pad=gauss((Y-54)/37,(ax-51)/26)*smooth(-2,74,Z);
  X+=sign(X)*2.52*pad;
  Z+=1.96*pad;
  Y+=.94*gauss((Y-55)/12,(ax-27)/14)*facePlane;
  // Round the tip into the alar crease and add the small midline roll
  // above the upper lip. Roll the chin into the throat under the jaw.
  X*=1+.061*gauss((Y-71)/10,X/18)*base;
  Z+=2.38*gauss((Y-70)/7,(abs(X)-7)/6)*base;
  Y-=1.17*gauss((Y-68)/6,X/8)*base;
  Z+=1.35*gauss((Y-54)/8,(abs(X)-6)/4)*facePlane;
  Z+=4.8*gauss((Y+19)/12,(Z-66)/40);
  Y-=2.41*gauss((Y+19)/14,(Z-73)/39);
  X*=1+.061*smooth(11,50,ax)*(1-smooth(-5,27,Y))*smooth(-80,-24,Y);
  X*=1-.024*gauss((Y-134)/46,(ax-72)/21);
  // Keep the cheeks continuous from the temple to the jaw and take
  // projection off the tip in profile without narrowing the wings.
  X+=sign(x)*1.64*gauss((Y-87)/38,(ax-66)/13)*smooth(1,36,Z);
  Z-=2.93*gauss((Y-74)/15,X/17)*smooth(104,124,Z);
  Y+=5.91*gauss((Y+6)/21,(Z-85)/54);
  Z-=2.8*gauss((Y-13)/14,(Z-98)/29);
  if(part===0||part===4||part===2){
    const blink=gauss((Y-112)/10,(ax-32)/22)*front;
    // Lids are asymmetric, particularly the smaller aperture on the left.
    const hood=gauss((Y-116)/5,(ax-29)/17)*front;
    Y-=hood*(.26+1.27*smooth(2,-35,x));
    Z+=1.22*hood;
    Y-=.94*blink*smooth(33,47,ax);
    const crease=gauss((Y-120)/1.9,(ax-31)/19)*front;
    Z-=.95*crease;
  }
  return [X,Y,Z];
}

function load(name) {
  const bytes=fs.readFileSync(file(name));
  return new Float32Array(bytes.buffer,bytes.byteOffset,bytes.length/4);
}
// The forehead extends higher than the original crop. Relax the old
// clump normals that would otherwise catch light below the new hairline.
function blendForehead(v,indices){
  const guide=new Map();
  const count=v.length/10;
  for(let id=0;id<count;id++){
    let a=id*10;
    if(v[a+8]!==0 || v[a+1]<.139 || v[a+2]<.036)continue;
    const top=.201-.034*smooth(.029,.075,abs(v[a]));
    const amount=smooth(.14,.165,v[a+1])*(1-smooth(top-.012,top+.009,v[a+1]))*smooth(.037,.068,v[a+2]);
    if(amount>.0001)guide.set(id,{amount,near:new Set(),normal:[0,0,0]});
  }
  for(let i=0;i<indices.length;i++){
    let f=guide.get(indices[i]);
    if(!f)continue;
    for(let j=0;j<3;j++)f.near.add(10*indices[i-i%3+j]+3);
  }
  for(let pass=0;pass<11;pass++){
    for(const {near,normal} of guide.values()){
      normal.fill(0);
      for(let off of near)for(let k=0;k<3;k++)normal[k]+=v[off+k];
      const sum=hypot(...normal)||1;
      for(let k=0;k<3;k++)normal[k]/=sum;
    }
    for(const [id,{normal,amount}] of guide){
      let a=10*id+3;
      for(let k=0;k<3;k++)v[a+k]+=(normal[k]-v[a+k])*.68*amount;
      const length=hypot(v[a],v[a+1],v[a+2])||1;
      for(let k=0;k<3;k++)v[a+k]/=length;
    }
  }
}
function reshape(suffix) {
  const input='lead'+suffix, output='finger'+suffix;
  const v=load(input+'.vertices');
  const channels=[0,1,2].map(n=>load(input+'.channel'+n));
  const axes=[0,1,2];
  for(let i=0; i<v.length/10; i++){
    const k=10*i, m=4*i, part=v[k+8];
    const p=axes.map(a=>v[k+a]*1000);
    const q=sculpt(p,part);
    // Inverse transpose of the local deformation gradient. Preserve
    // distinct normals across UV seams and the back of each strand.
    const d=axes.map(a=>{
      const shifted=p.slice();
      shifted[a]+=.02;
      return sculpt(shifted,part).map((x,j)=>(x-q[j])/.02);
    });
    const cofactor=axes.map(a=>cross(d[(a+1)%3],d[(a+2)%3]));
    const normal=axes.map(a=>axes.reduce((n,j)=>n+cofactor[j][a]*v[k+3+j],0));
    const length=hypot(...normal)||1;
    for(const data of channels) {
      const pose=sculpt(p.map((x,j)=>x+1000*data[m+j]),part);
      axes.forEach(j=>data[m+j]=(pose[j]-q[j])*.001);
    }
    for(const j of axes) {
      v[k+j]=q[j]*.001;
      v[k+3+j]=normal[j]/length;
    }
  }
  if(!suffix){
    const raw=fs.readFileSync(file('lead.elements'));
    blendForehead(v,new Int32Array(raw.buffer,raw.byteOffset,raw.length/4));
  }
  for(const [name,data] of [['vertices',v],...channels.map((ch,n)=>['channel'+n,ch])]) {
    if (!data.every(Number.isFinite)) throw Error('Invalid '+name);
    fs.writeFileSync(file(output+'.'+name),data);
  }
  fs.copyFileSync(file(input+'.elements'),file(output+'.elements'));
  console.log(output,v.length/10,'vertices');
}
reshape('');
reshape('_groom');

const sidepart=require('./sidepart.cjs');
const indices=label=>{
  const a=load(label+'.elements');
  return new Int32Array(a.buffer,a.byteOffset,a.length);
};
const cut=sidepart(load('finger.vertices'),indices('finger'),
    load('finger_groom.vertices'),indices('finger_groom'),
    [0,1,2].map(k=>load('finger_groom.channel'+k)));
for(const key of ['vertices','elements'])fs.writeFileSync(file('finger_groom.'+key),cut[key]);
cut.channels.forEach((a,k)=>fs.writeFileSync(file('finger_groom.channel'+k),a));
console.log('Groom with swept part',cut.vertices.length/10);
