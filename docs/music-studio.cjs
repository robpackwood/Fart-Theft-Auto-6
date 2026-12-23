// Gas City session. Stock Node, deterministic arrangements, no sample libraries.
const fs = require('node:fs')
const {sin,cos,min,max,round,exp,tanh,sqrt,PI} = Math
const hz = pitch => 440*2**((pitch-69)/12)
const TAU = 2*PI
const SR = 44100
let seed
function reseed(value) { seed = value }
function noise() {
  seed = (Math.imul(seed,1664525)+1013904223) >>> 0
  return seed/2147483648 - 1
}
function wav(file,channels,rate = SR) {
  const n = channels[0].length, count = channels.length
  const data = Buffer.alloc(44+n*count*2)
  data.write('RIFF'); data.writeUInt32LE(data.length-8,4); data.write('WAVEfmt ',8)
  data.writeUInt32LE(16,16); data.writeUInt16LE(1,20); data.writeUInt16LE(count,22)
  data.writeUInt32LE(rate,24); data.writeUInt32LE(rate*count*2,28)
  data.writeUInt16LE(count*2,32); data.writeUInt16LE(16,34)
  data.write('data',36); data.writeUInt32LE(data.length-44,40)
  let peak=0, power=0
  channels.forEach((ch,c)=>{
    for(let i=0;i<n;i++) {
      const a=ch[i]
      if(!Number.isFinite(a)) throw new Error('Invalid signal at frame '+i)
      peak=max(peak,Math.abs(a)); power+=a*a
      data.writeInt16LE(round(32767*max(-1,min(1,a))),44+2*(i*count+c))
    }
  })
  if(peak>1) throw new Error('Clipping '+file)
  fs.writeFileSync(file,data)
  console.log(file,(n/rate).toFixed(1)+'s',count+'ch',rate+'Hz',
    (20*Math.log10(peak)).toFixed(1)+'dB peak',(10*Math.log10(power/n/count)).toFixed(1)+'dB RMS')
}

function session(bpm,bars,swing) {
  const beat=60/bpm, N=round(4*beat*bars*SR), lane=()=>new Float32Array(N)
  const l=lane(), r=lane(), send=lane(), echo=lane(), duck=lane()
  function play(at,duration,gain,pan,room,fn,delay=0) {
    const swung = (Math.round(at*4)%2 === 1 ? swing : 0)
    const start = round(((at+swung)*beat + noise()*.0027)*SR) + N
    const count=round(duration*SR)
    const gl=sqrt(1-pan), gr=sqrt(1+pan)
    for(let i=0;i<count;i++) {
      const t=i/SR, j=(i+start)%N
      const a=fn(t,i)*gain*min(1,i/25,(count-i)/min(count/4,420))
      l[j]+=gl*a; r[j]+=gr*a; send[j]+=a*room; echo[j]+=a*delay
    }
  }
  function kit(at,kind,g,pan=0) {
    const vel=g*(1+noise()*.07)
    let a=0,b=0,c=0
    if(kind==='kick'){
      for(let i=0;i<SR*.22;i++) {
        const j=(round(at*beat*SR)+i)%N
        duck[j]=max(duck[j],g*exp(-i*12/SR))
      }
      play(at,.37,vel*.62,0,.038,t=>{
        a+=.23*(noise()-a)
        return tanh(1.4*sin(TAU*(49*t+2.56*(1-exp(-27*t))+.74*(1-exp(-220*t))))*exp(-12*t)+a*1.1*exp(-244*t))
      })
    } else if(kind==='snare'||kind==='rim'){
      const rim=kind==='rim', f=rim?397:184
      play(at,.26,vel*(rim?.27:.36),pan,.43,t=>{
        a+=.69*(noise()-a);b+=.11*(a-b)
        return (1.03*sin(TAU*(t*f+.21*(1-exp(-t*124))))+.52*sin(TAU*1.64*f*t))*exp(-t*(rim?51:34))+
          (a-b)*(rim?.66:1.34)*exp(-t*21)+.23*sin(TAU*t*(rim?1714:935))*exp(-t*78)
      })
    } else if(kind==='clap'){
      play(at,.31,vel*.38,pan,.65,t=>{
        a+=.34*(noise()-a);b+=.089*(a-b)
        const snap=t<.026?exp(-155*(t%.010)):1.1*exp(-22*(t-.026))
        return (a-b)*2.1*snap
      })
    } else if(kind==='hat'||kind==='open'||kind==='ride'||kind==='shake'){
      const rate={hat:61,open:11,shake:32,ride:4.2}[kind]
      play(at,min(1.5,6/rate),vel*(kind==='ride'?.095:.128),pan,.26,t=>{
        const x=noise()
        a+=.48*(x-a); b+=.54*(a-b)
        const metal=.23*sin(t*TAU*6119)*sin(t*TAU*1797)+.21*sin(t*TAU*4283)*sin(t*TAU*2599)
        return ((x-a)*.4+(a-b)*1.3+metal)*exp(-t*rate)*min(1,t*(kind==='shake'?90:620))
      })
    } else {
      const f=kind==='conga'?212:kind==='bongo'?336:kind==='tom'?134:96
      play(at,.31,.24*vel,pan,.35,t=>{
        a+=.69*(noise()-a)
        return ((sin(TAU*(f*t+.59*(1-exp(-42*t))))+.36*sin(TAU*f*t*1.51))*exp(-t*16)+a*.64*exp(-t*140))
      })
    }
  }
  function note(at,midi,beats,amp,voice,pan=0,delay=0,bend=0) {
    const freq=hz(midi), w=TAU*freq, len=beats*beat, g=amp*(1+noise()*.06)
    let memory=0
    const vibrato=noise()*PI
    if(voice==='bass') {
      play(at,len+.05,g,pan,.025,t=>{
        const x=w*(t+.0012*(1-exp(-t*78))+bend*.006*(1-exp(-t*25)))
        memory+=.24*(noise()-memory)
        const string=sin(x)+.52*sin(2*x+.19)+.21*sin(3.004*x)*exp(-7*t)+.094*sin(5*x)*exp(-18*t)
        return (tanh(1.48*string)*.83+memory*.72*exp(-t*95))*exp(-t*1.95)*min(1,t*590)*exp(-max(0,t-len)*90)
      })
    } else if(voice==='rhodes') {
      play(at,len+.20,g,pan,.41,t=>{
        const x=w*t
        const tine=.53*exp(-t*8)*sin(x*1.997)+.16*exp(-t*61)*sin(x*7.01)
        const core=sin(x+tine)+.21*sin(x*2.005)*exp(-t*1.6)+.31*sin(x*.996+.13)
        return core*(.89+.11*cos(31*t+vibrato))*exp(-2.16*t-21*max(0,t-len))*min(1,t*358)
      },delay)
    } else if(voice==='guitar'||voice==='mute') {
      // Pluck a fractional-length string with an angled pick and lossy bridge.
      const period=SR/freq-.5, steps=Math.floor(period), frac=period-steps
      const line=new Float32Array(steps)
      let mean=0,prev=0,bridge=0,body=0
      for(let i=0;i<steps;i++){
        prev+=.47*(noise()-prev)
        line[i]=prev+.38*sin(i*TAU/steps)
        mean+=line[i]/steps
      }
      for(let i=0;i<steps;i++) line[i]-=mean
      prev=line[steps-1]
      play(at,len+.075,g,pan,.34,(t,i)=>{
        const k=i%steps,s=line[k],tap=(s+prev)*.5
        prev=s
        line[k]=(tap*(1-frac)+bridge*frac)*(voice==='mute'?.88:.990)
        bridge=tap
        body+=.073*(s-body)
        return tanh(2.4*s-body*1.65)*exp(-max(0,t-len)*64)
      },delay)
    } else if(voice==='pad') {
      play(at,len+.38,g,pan,.72,t=>{
        const x=w*t+.15*sin(t*18+vibrato)
        return (sin(x)+.4*sin(x*2.002)+.82*sin(x*.995+.32)+.21*sin(x*3.018))*
          min(1,t*6)*(1-.10*cos(t*4.7))*exp(-max(0,t-len)*12)
      })
    } else if(voice==='brass'||voice==='reeds'){
      const reed=voice==='reeds'
      play(at,len+.12,g,pan,.35,t=>{
        const lift=1-exp(-t*94)
        const lip=1-exp(-t*38)
        const x=w*(t+.00156*(1-exp(-t*49))*(bend-.8))+.24*sin(t*34+vibrato)*min(1,t*4)
        const tone=x+(.34+.26*exp(-t*9))*sin(x-.26)
        const brass=sin(tone)+.43*sin(2*tone)+.28*sin(3*tone)+.16*sin(4*tone)+.1*sin(5*tone)
        const sax=sin(x)+.58*sin(x*2+.66)+.34*sin(x*3)+.12*sin(x*4.001)+.09*sin(x*5)
        memory+=.24*(noise()-memory)
        return (reed?sax:brass)*lift*(.66+lip*.31)*exp(-max(0,t-len)*38-t*1.24)+
          memory*.25*lift*exp(-t*15)
      },delay)
    } else {
      // A steel-pan response in the verses and a wide, bent synth hook on the road.
      const panDrum=voice==='pan'
      play(at,len+.19,g,pan,.46,t=>{
        const x=w*(t+bend*.0026*(1-exp(-t*45)))+.23*min(1,t*5)*sin(t*34+vibrato)
        const bell=sin(x)+.49*sin(x*2.004)*exp(-4*t)+.30*sin(x*3.03)*exp(-10*t)+.29*sin(x*4.72)*exp(-44*t)
        const lead=sin(x+.26*sin(x*2))+.38*sin(x*2.007)+.30*sin(x*.992)+.16*sin(x*3.03)
        return (panDrum?bell:lead)*min(1,t*(panDrum?575:135))*exp(-max(0,t-len)*31-(panDrum?4.65:1.04)*t)
      },delay)
    }
  }
  function print(file) {
    // Circular dotted-eighth tape returns and a stereo plate. Prime-length
    // combs are warmed for the last two seconds before printing the downbeat.
    for(let tap=1;tap<=4;tap++){
      const k=round(.75*beat*SR*tap)
      let shelf=0
      for(let i=-160;i<N;i++){
        shelf+=.32*(echo[(i+N-k)%N]-shelf)
        if(i>=0) (tap%2?r:l)[i]+=shelf*.46**(tap-1)
      }
    }
    for(const [ch,ms] of [[l,37],[l,53],[l,71],[r,43],[r,59],[r,79]]){
      const size=round(ms*.001*SR)+3
      const delay=new Float32Array(size)
      let lp=0
      for(let i=-2*SR;i<N;i++){
        const k=(i+SR*2)%size
        lp+=.40*(delay[k]-lp)
        delay[k]=send[(i+N)%N]+lp*.57
        if(i>=0) ch[i]+=lp*.223
      }
    }
    // Preserve stereo image through a linked compressor with a gentle tape knee.
    let detector=0,hpL=0,hpR=0
    for(let i=-SR;i<N;i++){
      const j=(i+N)%N
      hpL+=.00266*(l[j]-hpL); hpR+=.00266*(r[j]-hpR)
      const a=l[j]-hpL,b=r[j]-hpR
      const p=max(Math.abs(a),Math.abs(b))
      detector+=(p-detector)*(p>detector?.0048:.00022)
      const gain=1.72*(1-duck[j]*.107)/(1+.84*max(0,detector-.245))
      if(i>=0){ l[i]=.892*tanh(gain*a); r[i]=.892*tanh(gain*b) }
    }
    wav(file,[l,r])
  }
  return {kit,note,print}
}
module.exports={session,wav,reseed,noise,SR,TAU}
