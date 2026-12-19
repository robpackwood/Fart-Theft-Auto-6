// node docs/motor-studio.cjs
// Original Gas City motor, street and action sounds. No external recordings.
const fs = require('node:fs')
const path = require('node:path')
const {noise, reseed, SR, TAU, wav} = require('./music-studio.cjs')
const {abs, min, max, cos, sin, exp, tanh, sqrt, round, floor} = Math
const root = path.join(__dirname, '..')
const bank = [], cuts = []
let size = 0
reseed(65201)

// Keep the index in the source project so playback needs no file parser,
// sample synthesis, random access to disk or additional export filters.
function print(name, seconds, render, loop = false) {
  const length = round(SR*seconds), overlap = loop ? round(SR*.15) : 0
  const data = new Float32Array(length)
  let dc = 0
  for (let i = 0; i < length+overlap; i++) {
    const x = render(i/SR)
    dc += .0026*(x-dc)
    if (i < length) data[i] = x-dc
    else {
      // Smoothly hand the end of a continuous take back to its beginning.
      const j = i-length, fade = .5-.5*cos(Math.PI*j/overlap)
      data[j] = (x-dc)*(1-fade) + data[j]*fade
    }
    if (!loop) data[i] *= min(1, i/32, (length-1-i)/900)
  }
  const rms = sqrt(data.reduce((a, x) => a+x*x,0)/length)
  const peak = data.reduce((a,x) => max(a,abs(x)),0)
  const gain = loop ? .253/rms : 1.8/peak
  for (let i = 0; i < length; i++) data[i] = .90*tanh(data[i]*gain)
  cuts.push('\t&"'+name+'": Vector2i('+size+', '+(loop ? length : -length)+'),')
  size += length
  bank.push(data)
}
const loop = (name,seconds,fn) => print(name,seconds,fn,true)
const env = (t,attack,hold,release) => t < 0 ? 0 : min(1,t/attack)*exp(-max(t-hold,0)/release)
function filter(hz) {
  const a = 1-exp(-TAU*hz/SR)
  let y=0
  return x => (y += a*(x-y))
}
function hiss(low,high) {
  const bottom=filter(low), top=filter(high)
  return () => { const x = noise(); return top(x)-bottom(x) }
}
// Damped resonances. The same excitation rings the exhaust chambers, door
// skin, roadside joints and springs, with different tuning and decay times.
function mode(hz,decay) {
  const r=exp(-1/(decay*SR)), a=2*r*cos(TAU*hz/SR), b=r*r, g=sin(TAU*hz/SR)
  let u=0, v=0
  return x => {
    const y = a*u-b*v+g*x
    v=u
    return (u=y)
  }
}

// A crank cycle takes two turns. Fire one pulse per cylinder, include
// runner length differences and give each firing a slightly different
// pressure. Pitch changes at runtime follow the angular speed of the crank.
function motor(cylinders, rpm, throttle) {
  const wagon=cylinders===6, idle=rpm<1200
  const delays = wagon ? [0,.025,-.06,.11,-.02,.042] : [0,-.035,.02,.047]
  const strength = wagon ? [1,.73,.94,.93,.71,.85] : [1,.70,.94,.79]
  const body=mode(wagon?111:131,.008), pipe=mode(wagon?202:244,.0036)
  const head=mode(wagon?415:534,.002), intake=mode(wagon?692:837,.0012)
  const breath=hiss(450,2650), blow=hiss(60,710), flutter=filter(14)
  const freq=rpm*cylinders/120
  let crank=0, last=-1, amp=0, t0=0
  return t => {
    crank += freq*(1+flutter(noise())*.1+sin(t*13.1)*(idle?.012:.003))/SR
    const slot=floor(crank+.15), cylinder=slot%cylinders
    if (slot>last && crank-slot>delays[cylinder]) {
      amp = strength[cylinder]*(1+noise()*(idle?.20:.08))
      last = slot
      t0 = t
    }
    const dt=t-t0, pressure=amp*(exp(-dt*1800)-exp(-dt*9100))
    const combustion=pressure*(1+noise()*.65)
    const bark=body(combustion)+pipe(combustion)*.61
    const metal=head(combustion)+intake(combustion)*.74
    const induction=(breath()*3.5+blow()*8.8)*(.52+pressure)
    const fan=sin(TAU*crank*2.5+.5*sin(TAU*crank))*1.1
    return throttle ? bark*.13+metal*.74+induction+fan : bark+metal*.26+induction*.59
  }
}
for (const [label,count] of [['sedan',4],['wagon',6]]) {
  loop(label+'_idle',2,motor(count,960,false))
  loop(label+'_block',2,motor(count,3360,false))
  loop(label+'_intake',2,motor(count,3360,true))
}

// Rolling contact, wheel slip and gearbox.
const roll=hiss(38,340), rubber=hiss(320,2000), stones=hiss(640,5800), air=hiss(90,840)
const shake=filter(11), fleck=filter(1720)
loop('road',3,t => roll()*2.2+rubber()*(.40+.055*sin(t*372))+.023*sin(t*910))
loop('air',4,t => air()*(.7+sin(t*5)*.12+sin(t*8)*.07)+rubber()*.19)
let grain=0
loop('gravel',3,t => {
  if (noise()>.986) grain=.45+noise()*.42
  grain *= .984
  return roll()*1.15+fleck(noise())*.56+stones()*grain*2.6
})
let squeal=0
loop('scrub',2,t => {
  squeal += TAU*(772+shake(noise())*1790+36*sin(29*t)+45*sin(19*t))/SR
  return sin(squeal+.33*sin(2*squeal))*.50+sin(1.371*squeal)*.24+rubber()*2.45+stones()*.46
})
loop('reverse',2,t => sin(TAU*610*t+.24*sin(89*t))+.37*sin(TAU*1220*t)+rubber()*.48)

// Landscape. Water ticks rise in pitch as each small bubble collapses.
const leaves=hiss(870,5000), breeze=hiss(125,650), splash=hiss(320,3800)
let bubble=0, hz=0, level=0
loop('river',6,t => {
  if (noise()>.9967) {
    level=.15+.14*noise()
    hz=1270+966*noise()
  }
  bubble += TAU*hz/SR
  hz *= 1.00085
  level *= .993
  return breeze()*.84+splash()*(.29+.05*sin(t*17))+sin(bubble)*level
})
loop('surf',8,t => {
  const breaker=.5+.5*sin(t*1.64+sin(t*2)*.36)
  return roll()*(1+breaker)+splash()*(.08+.38*breaker**2)+stones()*.04
})
loop('branches',6,t => {
  const gust=.56+.21*sin(t*2.38)+.13*sin(t*3.41)
  return breeze()*gust+leaves()*(gust**2*.38+.013*sin(t*34))
})
loop('night',6,t => {
  const call = (speed, tone) => max(0,sin(t*speed))**3*sin(t*TAU*tone)
  return .16*call(101,3320)*max(0,sin(6.1*t))+.12*call(130,4040)*max(0,cos(4.3*t))+breeze()
})
loop('town',8,t => {
  const distance=1.61+sin(t*.81)
  return breeze()*.64+roll()+rubber()*.15+.018*sin(537*t-21*cos(.98*t))/distance
})

function chirps(name,score) {
  print(name,1.65,t => {
    let y=0
    for (const [at,length,start,end,depth] of score) {
      const u=(t-at)/length
      if (u<0 || u>1) continue
      const phase=TAU*(t-at)*(start+.5*u*(end-start))+depth*sin((t-at)*162)
      y += sin(u*Math.PI)**.7*(sin(phase)+.24*sin(2*phase)+.1*sin(3*phase)+.05*noise())
    }
    return y
  })
}
chirps('finch',[[0,.085,2080,3900,1],[.13,.11,2060,3400,2],[.29,.23,3500,1750,3],
  [.76,.06,2900,4100,2],[.88,.14,2700,2320,3]])
chirps('robin',[[0,.19,2010,1610,1],[.22,.08,2100,2710,2],[.36,.19,2460,1850,4],
  [.64,.085,2110,1860,2],[.81,.12,2650,1950,1],[.98,.15,2110,1670,3]])
chirps('gull',[[0,.17,580,1030,1],[.15,.52,1030,640,1],[.9,.13,760,1070,1],[1.02,.47,1120,760,1]])

function thud(t,hz,decay) {
  if (t<0) return 0
  const f=TAU*t*hz
  return (sin(f+.6*sin(f))+.61*sin(f*1.64)+noise()*.44)*exp(-t/decay)
}
function snap(t) {
  return thud(t,577,.009)+thud(t-.008,1624,.013)*.5
}
const latch=t => snap(t)*.58+thud(t-.018,149,.044)+thud(t-.026,76,.057)*.93+snap(t-.049)*.38
print('door',.44,t => snap(t)*.26+rubber()*.44*env(t,.04,.05,.05)+latch(t-.132))
let starter=0
print('start',1.0,t => {
  starter+=TAU*(570+64*sin(109*t)+205*t)/SR
  return latch(t)*.74+(sin(starter+.58*sin(starter*2))*.14+sin(starter*.16)*.24+rubber()*.41)*
    env(t-.106,.012,.24,.04)+thud(t-.352,82,.055)+thud(t-.407,121,.095)*.70
})
print('shift',.30,t => thud(t,88,.024)+snap(t-.039)*.45+thud(t-.047,121,.033))
print('joint',.28,t => thud(t,69,.032)+thud(t-.013,124,.046)+rubber()*.48*env(t,.006,.025,.028))
print('ratchet',.27,t => snap(t)+snap(t-.046)+snap(t-.079)*.77+thud(t-.11,151,.021))
print('brake',.42,t => (rubber()+.067*sin(TAU*(2020*t-320*t*t)))*env(t,.055,.14,.049)+thud(t-.19,83,.038)*.25)
print('overrun',.47,t => thud(t,108,.037)+thud(t-.078,132,.021)*.48+thud(t-.165,92,.037)*.37)
print('wiper',.69,t => rubber()*env(t,.13,.39,.11)+.25*thud(t,240,.028)+thud(t-.58,158,.032)*.41)
print('glass',.73,t => snap(t)*.42+(.13*sin(TAU*t*171+.86*sin(58*t))+rubber()*.37)*env(t,.03,.49,.03)+thud(t-.546,133,.026)*.41)
print('boost',1.04,t => thud(t,57,.057)+(.23*sin(TAU*(226*t+940*t*t))+breeze()*4+stones()*.44)*env(t,.071,.24,.16))
print('flyby',.71,t => (breeze()*2+rubber()+.12*sin(TAU*(210*t-70*t*t)))*env(t,.15,.16,.13))
print('vent',1.24,t => (stones()*.35+air()*.86)*env(t,.2,.44,.158))
print('launch',.64,t => (air()*1.57+splash()*.47+.081*sin(TAU*(251*t+1470*t*t)))*env(t,.034,.079,.109))
print('refill',1.08,t => {
  let sip=0
  for(let n=0;n<5;n++) {
    const u=t-n*.12
    if (u>0) sip+=sin(TAU*u*(214+n*48+1580*u))*env(u,.008,.026,.025)
  }
  return sip+.3*snap(t)+.56*sin(TAU*t*1320)*env(t-.68,.003,0,.081)
})
print('token',.71,t => {
  const gold=(u,f) => env(u,.002,.005,.098)*(sin(TAU*f*u)+.24*sin(TAU*f*2.28*u))
  return gold(t,1046.5)+gold(t-.096,1568)+gold(t-.173,2093)*.68
})
for (const [model,hz1,hz2] of [['horn',402,503],['honk',321,379]]) {
  print(model,.58,t => {
    const reed=f=>{
      const a=TAU*f*(t+.0011*exp(-t*78))
      return sin(a+.49*sin(a*2))+.45*sin(a*2)+.24*sin(a*3)+.14*sin(a*5)
    }
    return (reed(hz1)+reed(hz2))*env(t,.023,.305,.021)+.19*snap(t)+.18*snap(t-.333)
  })
}
const pcm = new Float32Array(size)
let offset = 0
for (const data of bank) {
  pcm.set(data, offset)
  offset+=data.length
}
wav(path.join(root,'assets','motors.wav'),[pcm])
fs.writeFileSync(path.join(root,'scripts','motor_cuts.gd'),
  'extends RefCounted\n\n# Generated by docs/motor-studio.cjs. Start frame and length, negative for one-shots.\n'+
  'const CUTS := {\n'+cuts.join('\n')+'\n}\n')
