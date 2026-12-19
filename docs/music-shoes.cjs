// Offline sneaker foley. Each surface has six ordinary contacts and two
// landings. Fixed-length cells let the game select a shoe without timing seeks.
const {noise,reseed,wav,TAU} = require('./music-studio.cjs')
const path = require('node:path')
const rate=32000, frames=12800, bank=new Float32Array(5*8*frames)
const {round,abs,min,max,exp,sin,sqrt} = Math
reseed(37319)
const rand=(lo,hi)=>lo+(hi-lo)*(.5+.5*noise())
function render(surface,take) {
  const grass=surface===1, wet=(surface===2||surface===4), hard=surface>=3, land=take>=6
  const dst=new Float32Array(frames), size=rand(.91,1.07)
  const start = rand(.016,.032)
  const heel=land?.65:rand(.44,.65), toe=land?.38:rand(.16,.34)
  // Band-limit independent random grains on each contact. Heel compression,
  // sole flattening and release occur on different time scales.
  function rub(offset,decay,attack,low,high,gain) {
    let a=0,b=0,c=0
    const l=1-exp(-TAU*low/rate), h=1-exp(-TAU*high/rate)
    const first=round(offset*rate)
    const scale=gain/sqrt(h)
    for(let i=0;i<6*decay*rate&&first+i<frames;i++){
      const t=i/rate
      a+=(noise()-a)*h; b+=(a-b)*h; c+=(b-c)*l
      dst[first+i]+=(b-c)*scale*min(1,t/attack)*exp(-t/decay)
    }
  }
  function compress(at,g) {
    rub(at,.022*size,.003,50,113,g*1.56)
    rub(at+.006,.017,.002,145,350,g*.72)
    rub(at+.001,.008,.0016,330,hard?2110:1335,g*(grass?.20:.49))
    rub(at+.011,.021,.006,360,1000,g*.30)
  }
  compress(start,heel)
  const sole=start+rand(.043,.088)*(land?.63:1)
  compress(sole,toe)
  rub(0,.021,.012,370,2350,rand(.061,.159))
  rub(sole+.013,.036,.017,620,2870,rand(.10,.17))
  const brush=sole+rand(.018,.053)
  rub(brush,.046,.024,920,3290,rand(.066,.122))
  for(let i=0;i<16;i++) rub(brush+rand(.003,.079),rand(.002,.012),.001,1380,3890,rand(.014,.047))
  if(land){
    compress(start+.038,.56)
    rub(start+.012,.046,.008,33,126,1.22)
    rub(sole+.05,.042,.006,386,1640,.16)
  }
  // Grit breaks loose on the street. Grass bends in bunches. Rigid pavers
  // reflect a short snap, wet tread separates with a scatter of droplets.
  if(grass){
    rub(start,.052,.017,750,3650,.33)
    for(let j=0;j<56;j++) rub(start+rand(0,.143),rand(.002,.012),.002,1200,rand(2080,5100),rand(.024,.15))
  } else {
    for(let j=0;j<(hard?7:25);j++) rub(start+rand(0,.094),rand(.001,.006),.00045,870,rand(1890,4230),rand(.037,.103))
    if(hard) rub(sole+.003,.009,.001,590,2470,.36)
  }
  if(wet){
    rub(start,.046,.005,580,2140,.32)
    rub(sole+.006,.053,.011,1300,5780,.28)
    for(let j=0;j<(land?46:27);j++){
      const randRise=rand(5,14), f=rand(850,2970), dt=rand(.004,.013), amp=rand(.008,.036)
      const off=round((start+rand(.044,.205))*rate)
      for(let i=0;i<dt*rate*5;i++) {
        const t=i/rate
        dst[i+off]+=amp*sin(TAU*f*t*(.8+randRise*t))*min(1,t*670)*exp(-t/dt)
      }
    }
  }
  // The pavement reflects pressure under the sole. Remove subsonic drift.
  let low=0, sum=0
  for(let i=0;i<frames;i++){
    low+=.012*(dst[i]-low)
    dst[i]=(dst[i]-low+.13*(dst[i-513]||0)+.08*(dst[i-865]||0))*min(1,(frames-i)/900)
    sum+=dst[i]*dst[i]
  }
  const norm=(land?.125:.087)*sqrt(frames/sum)
  for(let i=0;i<frames;i++)bank[(surface*8+take)*frames+i] = .80*Math.tanh(dst[i]*norm)
}
for(let i=0;i<5;i++)for(let j=0;j<8;j++) render(i,j)
wav(path.join(__dirname,'../assets/shoe-contacts.wav'),[bank],rate)
