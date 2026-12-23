// Original kitchen foley. Run node docs/kitchen-sounds.cjs to regenerate.
const {hz,frames,cuts,wav}=require('./raspberry-studio.cjs')
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
let seed=7765
const rand=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296)
const tau=2*Math.PI
const smooth=x=>x<0?0:x>1?1:x*x*(3-2*x)
const samples={}
let y
function begin(ms){y=new Float64Array(frames(ms))}
function mix(start,len,voice,gain){
  start=frames(start)
  for(let k=0;k<frames(len)&&start+k<y.length;k++){
    const t=k/hz
    y[k+start]+=gain*voice(t,1000*t/len)*smooth(t*2150)*smooth((len-t*1000)/12)
  }
}
function strike(at,amp,pitch,decay=1) {
  // Hard short attack and two closely spaced flexural modes of an iron lid.
  const modes=[[1,.7,14],[1.032,.36,19],[2.17,.26,17],[3.32,.33,26],[5.63,.39,31],[8.56,.31,51],[10.2,.31,58]]
  for(const [ratio,gain,rate] of modes){
    const f=tau*pitch*ratio
    mix(at,480,t=>Math.sin(f*t)*Math.exp(-t*rate/decay),amp*gain)
  }
  mix(at,54,t=>Math.exp(-t*153)*(rand()-.5),amp*.91)
}
function bubble(at,pitch,amp){
  const ms=rand()*27+24
  mix(at,ms,(t,u)=>Math.sin(tau*t*pitch*(.89+.56*u))*smooth(u*11)*Math.exp(-u*3.2),amp)
}
function escaping(at,gain,duration){
  let b=0,low=0
  mix(at,duration,(t,u)=>{
    const a=rand()-.5
    b+=.63*(a-b)
    low+=.163*(a-low)
    return (b-low)*smooth(t*95)*Math.exp(-u*2.88)
  },gain)
}
function end(name){
  const pcm=Buffer.alloc(2*y.length)
  let peak=0
  for(let i=0;i<y.length;i++){
    y[i]=Math.tanh(y[i]+.089*(y[i-1260]||0)+.051*(y[i-2651]||0))*smooth((y.length-i)/frames(22))
    peak=Math.max(peak,Math.abs(y[i]))
  }
  assert(peak>.11)
  for(let i=0;i<y.length;i++)pcm.writeInt16LE(Math.round(y[i]*29200/peak),i*2)
  fs.writeFileSync(path.resolve(__dirname,'../assets/kitchen-'+name+'.wav'),wav(pcm))
  samples[name]=pcm
}
begin(605)
for(let j=0;j<22;j++)bubble(j*25+rand()*13,210+rand()*397,.63+rand()*.28)
escaping(118,.49,450)
strike(449,.31,503,.59)
strike(511,.29,489,.57)
end('simmer')
begin(941)
strike(16,.41,362)
escaping(36,1.74,285)
for(let j=0;j<9;j++)bubble(rand()*147+97,260+rand()*204,.17)
strike(534,1.13,338)
strike(588,.47,345,.7)
strike(617,.256,342,.5)
end('clank')
begin(1080)
escaping(0,1.77,302)
strike(4,.64,284,.71)
for(let j=0;j<22;j++)bubble(rand()*254+352,153+rand()*380,rand()*.392+.216)
strike(468,.88,303)
strike(556,1.7,285)
strike(630,1.13,387)
strike(711,.72,368)
strike(745,.39,391)
end('spill')
begin(819)
for(const [pitch,level] of [[1124,.68],[1133,.446],[1821,.173],[2883,.128],[3121,.14],[4118,.094]]){
  mix(0,818,t=>Math.sin(t*tau*pitch)*Math.exp(-t*(4+pitch*.0011)),level)
}
mix(0,49,t=>Math.exp(-t*113)*(rand()-.5),.36)
end('bell')
if(process.argv.includes('--listen')){
  begin(4580)
  for(const [at,sound,vol] of [[0,'bell',.27],[680,'simmer',.35],[1330,'clank',.36],[1330,'sousaphone',.55],[2090,'simmer',.28],[2950,'rocket',.62],[2950,'spill',.58]]){
    const pcm=samples[sound]||cuts.get(sound).pcm
    for(let j=0;j<pcm.length/2;j++)y[frames(at)+j]+=pcm.readInt16LE(j*2)*vol
  }
  const joined=Buffer.alloc(y.length*2)
  for(let j=0;j<y.length;j++)joined.writeInt16LE(Math.round(y[j]),j*2)
  fs.writeFileSync(path.resolve(__dirname,'../.build-tools/breeze/lunch-bell.wav'),wav(joined))
}
console.log('Baked',Object.keys(samples).length,'sounds for the kitchen')
