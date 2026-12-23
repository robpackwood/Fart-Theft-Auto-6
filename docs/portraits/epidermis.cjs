// Bake a tileable skin microrelief field. One repetition covers roughly
// 90 mm on a cheek. RG store the surface slope, B cavity and capillary
// variation, A stores discrete pigment spots (independent of skin tone).
const fs = require('fs')
const N=1024, mask=N-1, area=N*N
const height=new Float32Array(area), tone=new Float32Array(area), pigment=new Float32Array(area)
let seed=714358
function rand(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
const at=(x,y)=>(x&mask)+N*(y&mask)
const lerp=(a,b,k)=>a+(b-a)*k
const smooth=x=>x*x*(3-2*x)
function octave(n) {
 const f=Float32Array.from({length:n*n},()=>rand()*2-1)
 const tap=(x,y)=>f[(x&(n-1))+(y&(n-1))*n]
 return (x,y)=>{
   x=x*n/N; y=y*n/N
   const i=Math.floor(x),j=Math.floor(y),u=smooth(x-i),v=smooth(y-j)
   return lerp(lerp(tap(i,j),tap(i+1,j),u),lerp(tap(i,j+1),tap(i+1,j+1),u),v)
 }
}
const [flush,spot,grain,relief,warp,pinch]=[8,32,96+32,256,16,64].map(octave)
const sq=x=>x*x
function follicle(x,y,r,scale,depth,amount) {
 const m=Math.ceil(r*2.6)
 for(let j=-m;j<=m;j++) for(let i=-m;i<=m;i++){
   const k=at(Math.floor(x)+i,Math.floor(y)+j)
   const rr=sq((i-x%1)/(r*scale))+sq((j-y%1)/r)
   const core=Math.exp(-rr*1.35)
   const edge=Math.exp(-sq(rr-1.7)*1.23)
   height[k]+=depth*(0.146*edge-core)
   tone[k]+=depth*(0.06*edge-0.43*core)
   pigment[k]+=amount*(Math.exp(-rr*.71)+0.04*edge)
 }
}
// Alternate broad, fine and sparse deeper pores to avoid a grid.
for(let i=0;i<15360;i++){
 const x=N*rand(),y=N*rand()
 const d=0.45+0.63*rand()
 follicle(x,y,0.79+rand()*1.58,0.66+rand()*.53,d,0)
}
for(let i=0;i<450;i++){
 const x=N*rand(),y=N*rand()
 if(flush(x,y)>-.22)follicle(x,y,1.6+rand()**2*8,0.67+rand()*0.66,0.03,0.22+rand()*0.78)
}
// Fine companion pores form short, loosely aligned chains. Vary the
// density across the field so repeat sampling does not leave a grid.
for(let i=0;i<3200;i++){
 const x=N*rand(),y=N*rand(),a=warp(x,y)*2.6
 if(spot(x,y)<-.4)continue
 for(let j=-1;j<2;j++){
  const d=(4+3*rand())*j
  follicle(x+d*Math.cos(a)+N,y+d*Math.sin(a)+N,.65+rand()*.72,.78+rand()*.34,.32+rand()*.5,0)
 }
}
// Very shallow intersecting creases around islands of raised tissue.
for(let i=0;i<14500;i++){
 let x=rand()*N,y=rand()*N,t=(rand()>.53?-1:1)*0.64+0.76*(rand()-.5)+warp(x,y)*1.1
 const len=4+Math.floor(rand()**2*36), strength=.06+.17*rand()
 for(let j=0;j<len;j++){
  const z=Math.sin(Math.PI*j/len)*strength
  const u=Math.floor(x),v=Math.floor(y)
  for(let a=-1;a<3;a++)for(let b=-1;b<3;b++){
   height[at(u+a,v+b)]-=z*Math.exp(-1.2*(sq(u+a-x)+sq(v+b-y)))
  }
  x+=Math.cos(t); y+=Math.sin(t); t+=(rand()-.5)*.27
 }
}
// Branching colour underneath the surface has no corresponding groove.
// Keep the red/green normal channels free of that pigment.
function trace(x,y,a,len,r){
 const speed=.38+rand()*.23
 for(let j=0;j<len;j++){
  const f=Math.sin(Math.PI*j/len)*r
  const u=Math.floor(x),v=Math.floor(y)
  for(let dx=-2;dx<=2;dx++)for(let dy=-2;dy<=2;dy++)
   tone[at(u+dx,v+dy)]-=f*Math.exp(-.52*(sq(u+dx-x)+sq(v+dy-y)))
  if(j===Math.floor(len*.46)&&len>28)trace(x,y,a+(rand()>.5?1:-1)*.77,Math.floor(len*.47),r*.56)
  x+=Math.cos(a)*speed; y+=Math.sin(a)*speed
  a+=(rand()-.5)*.37
 }
}
for(let i=0;i<338;i++)trace(N*rand(),N*rand(),Math.PI*2*rand(),32+Math.floor(rand()*113),.037+.048*rand())
for(let y=0;y<N;y++)for(let x=0;x<N;x++){
 const k=at(x,y), f=flush(x,y), c=spot(x,y), g=grain(x,y)
 height[k]+=g*.17+relief(x,y)*.12+(rand()-.5)*.095+pinch(x,y)*.23
 tone[k]+=f*.24+c*.27+g*.18+height[k]*.21+(rand()-.5)*.15
}
const buffer=Buffer.alloc(area*4)
const byte=v=>Math.max(0,Math.min(255,Math.round(255*v)))
for(let y=0;y<N;y++)for(let x=0;x<N;x++){
 const k=at(x,y)
 buffer[4*k]=byte(.5+.46*(height[at(x-1,y)]-height[at(x+1,y)]))
 buffer[4*k+1]=byte(.5+.46*(height[at(x,y-1)]-height[at(x,y+1)]))
 buffer[4*k+2]=byte(.5+.47*tone[k])
 buffer[4*k+3]=byte(pigment[k]*(.8+.25*rand()))
}
fs.writeFileSync(require('path').resolve(__dirname,'../../.build-tools/portraits/epidermis.bin'),buffer)
