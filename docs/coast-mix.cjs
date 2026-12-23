// Gas City • deterministic stereo surf and the plunge. No sampled audio.
// node docs/coast-mix.cjs from the project directory.
const fs = require("fs")
let seed = 76922
const rand = () => ((seed = (Math.imul(seed,1664525)+1013904223)>>>0)/4294967296)
const rate=32000, tau=Math.PI*2, sin=Math.sin, exp=Math.exp
const lpf=hz=>{
  let s=0, k=1-exp(-tau*hz/rate)
  return n=>s+=k*(n-s)
}
function encode(path,channels,loop) {
  let n=channels[0].length
  if(loop) {
    const f=Math.floor(rate*.7)
    n-=f
    for(const track of channels) for(let i=0;i<f;i++){
      const a=tau*i/(4*f)
      track[i]=track[i]*sin(a)+track[n+i]*Math.cos(a)
    }
  }
  const b=Buffer.alloc(44+4*n)
  b.write('RIFF');b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16)
  b.writeUInt16LE(1,20);b.writeUInt16LE(2,22);b.writeUInt32LE(rate,24);b.writeUInt32LE(rate*4,28)
  b.writeUInt16LE(4,32);b.writeUInt16LE(16,34);b.write("data",36);b.writeUInt32LE(n*4,40)
  let peak=.02,rms=0
  for(const track of channels) for(let i=0;i<n;i++) peak=Math.max(peak,Math.abs(track[i]))
  for(let i=0;i<n;i++) for(let j=0;j<2;j++){
    let x=Math.tanh(channels[j][i]*1.65/peak)
    b.writeInt16LE(Math.round(x*31000),44+4*i+2*j)
    rms+=x*x
  }
  fs.writeFileSync("assets/"+path+".wav",b)
  console.log(path, Math.round(10*Math.log10(rms/(n*2))),"dB RMS")
}
function water(splash) {
  let n=Math.floor(rate*(splash?3.76:17.7))
  let track=new Float32Array(n),low=lpf(145),bottom=lpf(36),mid=lpf(920),air=lpf(5500)
  for(let i=0;i<n;i++){
    let t=i/rate, white=rand()*2-1
    let a=low(white),b=mid(white),c=air(white),d=bottom(a)
    let rumble=a-d,roar=b-a,salt=c-b
    if(splash){
      let thump=(sin(tau*(39*t+1.14*(1-exp(-t*103))))+.35*sin(tau*76*t))*exp(-t*15)
      let attack=1-exp(-t*33)
      let surge=exp(-1.89*t)+.28*exp(-Math.pow((t-.54)*6,2))
      track[i]=.41*thump+attack*(rumble*3.2*exp(-1.26*t)+roar*surge+salt*.37*surge+.6*d*exp(-.84*t))
    }else{
      let tide=.41+.25*sin(tau*t/5.67)+.12*sin(tau*t/3.4+2)+.08*sin(tau*t/1.42)
      let wave=Math.pow(tide+.1,2)
      track[i]=(.55+wave)*rumble+(.09+wave*.38)*roar+(.021+.23*wave)*salt
    }
  }
  if(splash) {
    for(let j=0;j<637;j++){
      let start=rate*(.05+2.96*Math.pow(rand(),1.74))|0
      let hz=125+1361*Math.pow(rand(),3)
      let duration=.012+5/hz
      let gain=(.012+.058*rand())*(1.28-.21*start/rate)
      for(let i=0;i<rate*duration*6;i++){
        const t=i/rate,u=t/duration
        track[start+i]+=sin(tau*hz*t*(1+.163*u))*gain*exp(-u)*(1-exp(-20*u))
      }
    }
    for(let i=0;i<n;i++)track[i]*=Math.min(1,(n-i)/(rate*.6))
  }
  return track
}
encode("breakers",[water(false),water(false)],true)
encode("kerplunk",[water(true),water(true)],false)
