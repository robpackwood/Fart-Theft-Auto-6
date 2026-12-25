// Legacy synthesized foley for tools that use the original patches.
// The live PCM bank contains edited Sound takes. Keep legacy exports separate.
// Bake each flutter, room reflection and little punchline into one reusable WAV.
// Notes are [onset ms, length ms, voice, frequency waypoints, volume, room].
const fs = require('node:fs')
const path = require('node:path')
const assert = require('node:assert/strict')
const root = path.resolve(__dirname,'..')
const hz = 44100
const frames = ms => Math.round(ms * hz / 1000)
const tau = 2 * Math.PI
const clamp = x => Math.min(1,Math.max(0,x))
function smooth(x){
  x=clamp(x)
  return x*x*(3-2*x)
}
function curve(points,u){
  const p=clamp(u)*(points.length-1)
  const i=Math.floor(p)
  return points[i]+(points[Math.min(i+1,points.length-1)]-points[i])*smooth(p-i)
}
// Seed by clip, so editing one performance leaves all the others alone.
function noise(name){
  let seed=2166136261
  for(const letter of name)seed=Math.imul(seed^letter.charCodeAt(0),16777619)
  return ()=>{
    seed^=seed<<13; seed^=seed>>>17; seed^=seed<<5
    return (seed>>>0)/2147483648-1
  }
}
// Bandpass with unity peak. Keep state local to one burst.
function chamber(){
  let z1=0,z2=0,a1=0,a2=0,b0=0
  return (x,f,q)=>{
    if(f){
      const phase=f*tau/hz
      const alpha=Math.sin(phase)/(2*q)
      b0=alpha/(1+alpha)
      a1=-2*Math.cos(phase)/(1+alpha)
      a2=1-2*b0
    }
    const y=x*b0+z1
    z1=z2-a1*y
    z2=-x*b0-a2*y
    return y
  }
}
// Relative variation per flap, hiss, splash, body size, gate depth,
// gate rate, squeal, opening fraction, bass and attack (ms).
const voices={
  rip:    [.22,.55,.08,1.00,.29, 13,.00,.52,.90,2.0],
  loose:  [.35,.62,.36, .94,.86, 19,.00,.39,.85,2.4],
  wet:    [.41,.51,.96, .88,.60, 16,.00,.42,.79,1.2],
  motor:  [.17,.41,.14, .83,.75, 11,.00,.42,1.1,1.7],
  tuba:   [.12,.26,.09, .81,.19,  8,.06,.62,1.3,3.1],
  bark:   [.27,.48,.16,1.27,.25, 10,.00,.43,.85,1.6],
  air:    [.13,1.2,.04,1.31,.13, 11,.25,.71,.31,6.0],
  reed:   [.06,.34,.08,1.27,.07,  9,.42,.54,.55,4.1],
  squeak: [.04,.46,.00,1.55,.07,  8,.73,.56,.39,2.7],
  melody: [.013,.17,.0,1.01,.09,  8,.24,.51,.84,3.0],
  rattle: [.43,.78,.24, .76,.91, 25,.00,.32,1.0,1.5],
  bass:   [.21,.49,.14, .71,.17,  8,.00,.51,1.5,1.9],
  creak:  [.26,.29,.04,1.13,.23,  7,.02,.25,.86,1.4],
}
function burst(dest,line,rand){
  const [when,ms,voice,notes,level=1]=line
  const [jitter,breath,splash,size,depth,speed,whine,duty,low,rise]=voices[voice]
  const start=frames(when),len=frames(ms)
  const r1=chamber(), r2=chamber(), r3=chamber(), clack=chamber()
  let phase=0, balloon=0, gate=0, shake=0, cycle=1, opening=duty, mass=1
  let tongue=0, hair=0, chest=0, loose=0, gust=0, throat=0, edge=0
  let pinch=0,previous=0,slap=0,pre=0
  const fold=chamber(), buzz=chamber()
  let valveAir=0,elastic=0,flapTime=1,lipSpeed=1,pressure=1
  const crackle=({
    wet:1.12,bark:1.07,loose:1.10,rip:1,motor:.72,bass:.65,rattle:1.22,
    tuba:.31,air:.46,creak:.59,reed:.19,squeak:.04,melody:.18
  })[voice]
  const lilt=6.4+rand()*1.2, wobble=rand()*tau
  for(let i=0;i<len;i++){
    const t=i/hz, u=i/len
    const white=rand()
    hair+=.39*(white-hair)
    chest+=.044*(hair-chest)
    throat+=.018*(chest-throat)
    gust+=.0031*(white-gust)
    shake+=.0017*(rand()-shake)
    gate+=tau*speed*(1+3*gust+.32*Math.sin(t*57+wobble))/hz
    const flap=smooth((Math.cos(gate)+.56)*1.1)
    const wave=curve(notes,u)
    const freq=wave*cycle*(1+.06*Math.sin(tau*lilt*t)*Math.min(1,7*jitter)+jitter*shake*5)
    phase+=freq/hz
    balloon+=tau*wave*(1+.027*Math.sin(41*t+wobble)+.009*Math.sin(117*t))/hz
    if(phase>=1||i===0){
      if(phase>=1)phase-=1
      cycle=1+jitter*rand()
      opening=duty*(1+.49*jitter*rand())
      mass=1+jitter*.87*rand()
      pinch=0
    }
    // Soft opening followed by a much faster closure. The next flap can
    // arrive early, close part way, or stall until pressure builds again.
    const open=phase/opening
    const valve=mass*smooth(open/.64)*(1-smooth((open-.67)/.33))
    if(open>.90&&!pinch){
      pinch=1
      slap=mass*(.78+.30*rand())
      flapTime=0
      lipSpeed=(.87+.22*rand())*size
      pressure=(.93+.34*rand())*mass
    }
    const jet=(valve-previous)*hz/(45+freq)
    previous=valve
    tongue+=.38*(jet-tongue)
    loose+=.12*(tongue-loose)
    const leak=(chest-throat)*3.8+(hair-chest)*.36
    const rustle=leak*breath*(.32+valve*.63+slap*.86)
    const impulse=clack(slap*white,i%32===0?1470*size:0,1.34)
    slap*=.982
    const raw=.29*loose+.091*tongue+1.45*rustle+.98*impulse
    // The thin outer membrane chatters at each closure. The two parts
    // resonate briefly at different frequencies as the lips loosen.
    flapTime+=lipSpeed/hz
    const a=flapTime
    const tick=pressure*Math.exp(-a*570)
    const trill=(Math.sin(tau*(800*a+.25*(1-Math.exp(-2200*a))))+
        .47*Math.sin(tau*1425*a))*tick
    valveAir+=.58*(white-valveAir)
    const flapNoise=valveAir*tick
    const tap=trill*1.36+flapNoise*1.45
    const zip=fold(tap,i%32===0?843*size:0,1.2)+.82*buzz(tap,i%32===0?1880*size:0,1.1)
    elastic+=.44*(zip-elastic)
    const spatter=(.5*zip+.16*elastic+.32*tap+.64*impulse)*crackle
    const form=size*(1+.28*(1-u)+.10*Math.sin(23*t)+.05*Math.sin(35*t+wobble))
    const refresh=i%32===0
    const lower=r1(raw,refresh?168*form:0,1.14)
    const nasal=r2(raw,refresh?494*form:0,1.85)
    const snap=r3(raw,refresh?1010*form:0,1.25)
    const lip=.27*low*(valve-.30)+.31*raw+.79*lower+.66*nasal+.43*snap+spatter
    const yelp=Math.sin(balloon+.4*Math.sin(2*balloon))+.21*Math.sin(2*balloon)+.09*Math.sin(3*balloon)
    const body=(1-whine)*lip+whine*yelp+whine*rustle*.5+.04*breath*valveAir
    const bend=1-depth*(1-flap)
    const env=smooth(i/frames(rise))*(1-smooth((u-.72)/.28))
    const attack=1+.41*Math.exp(-t*62)
    const v=Math.tanh(.98*body)*bend*attack
    pre+=.23*(v-pre)
    edge+=.036*(pre-edge)
    dest[start+i]+=level*env*(.69*v+.37*pre+.30*edge)
  }
  // Random little air pockets burst independently, some between the flaps.
  if(splash>0){
    for(let k=0;k<Math.round(splash*ms*.064);k++){
      const begin=Math.floor(rand()*.455*len+.46*len)
      const length=frames(15+8*rand())
      const base=(430+285*rand())*size
      const amp=level*(.035+.37*splash)*(.8+.4*rand())
      let p=0
      for(let i=0;i<length&&begin+i<len;i++){
        p+=tau*base*(1+.84*i/length)/hz
        const env=smooth(i/30)*Math.pow(1-i/length,2)*smooth((len-begin-i)/120)
        dest[start+begin+i]+=amp*env*(Math.sin(p)+.29*Math.sin(p*1.94)+.15*rand())
      }
    }
  }
}
function master(data,target=.234){
  let dc=0,low=0,energy=0,active=0
  for(let offset=0;offset<data.length;offset+=441){
    let rms=0
    const n=Math.min(441,data.length-offset)
    for(let j=offset;j<offset+n;j++){
      dc+=.0049*(data[j]-dc)
      low+=.32*(data[j]-dc-low)
      data[j]=.79*(data[j]-dc)+.29*low
      rms+=data[j]*data[j]
    }
    if(rms/n>.00055){
      active+=n
      energy+=rms
    }
  }
  assert(active>400)
  const gain=target/Math.sqrt(energy/active)
  const out=Buffer.alloc(data.length*2)
  for(let i=0;i<data.length;i++){
    const blank=smooth((data.length-1-i)/384)*smooth(i/28)
    const y=.904*Math.tanh(gain*1.23*data[i])*blank
    assert(Number.isFinite(y))
    out.writeInt16LE(Math.round(y*32767),i*2)
  }
  return out
}
function render(name,notes,room=0.1,target){
  const rand=noise(name)
  const n=frames(Math.max(...notes.map(a=>a[0]+a[1]))+48+(room>.2?120:0))
  const bus=new Float64Array(n)
  for(const note of notes)burst(bus,note,rand)
  if(room){
    const dry=bus.slice()
    for(const [delay,mix] of [[5,.8],[12,-.52],[19,.62],[31,.47],[44,.35],[69,.32],[103,.21],[153,.15]]){
      let mid=0
      for(let i=frames(delay);i<n;i++){
        mid+=.26*(dry[i-frames(delay)]-mid)
        bus[i]+=room*mix*mid
      }
    }
  }
  return master(bus,target)
}
function wav(pcm,rate=hz){
  const header=Buffer.alloc(44)
  header.write('RIFF',0)
  header.writeUInt32LE(pcm.length+36,4)
  header.write('WAVEfmt ',8)
  header.writeUInt32LE(16,16)
  header.writeUInt16LE(1,20)
  header.writeUInt16LE(1,22)
  header.writeUInt32LE(rate,24)
  header.writeUInt32LE(rate*2,28)
  header.writeUInt16LE(2,32)
  header.writeUInt16LE(16,34)
  header.write('data',36)
  header.writeUInt32LE(pcm.length,40)
  return Buffer.concat([header,pcm])
}

// The score. The rests are part of the joke. Most tails fit under the
// 550 ms cooldown. A separate voice can finish a delayed reply.
const cuts=new Map()
function take(id,caption,lines,room,level){
  assert(!cuts.has(id))
  cuts.set(id,{caption,pcm:render(id,lines,room,level)})
}
// Street
take('apology','PFFFRRT!',[
  [0,322,'rip',[136,83,73,67,69,57,37,33]],
  [481,101,'squeak',[343,512,255],.66]
])
take('sousaphone','BWOMP!',[
  [0,92,'loose',[46,98],.81],
  [64,370,'tuba',[82,128,116,80,62,36]],
  [291,118,'rattle',[69,33],.62]
])
take('elevator','FWEEEP!',[
  [0,133,'bark',[82,96,175]],
  [101,253,'reed',[152,216,288,367,391],.87],
  [373,137,'creak',[207,53,34],.88]
])
take('hiccups','P-P-PFFT!',[
  [0,83,'bark',[156,64,51]],
  [129,81,'bark',[166,84,68],.91],
  [237,271,'loose',[147,61,95,33]]
])
take('lovebird','PWEET!',[
  [0,184,'air',[121,297,351,294]],
  [287,84,'squeak',[370,450,361],.74],
  [401,115,'reed',[219,362,341],.63]
],.21)
take('molar','BRRRAAP!',[
  [0,468,'rip',[111,78,88,74,68,72,35,31]],
  [3,379,'bass',[62,45,42,40,34],.56]
])
take('plumbing','BLORP!',[
  [0,217,'wet',[133,77,43,71,42]],
  [226,117,'wet',[97,124,52],.89],
  [408,76,'wet',[69,41],.87]
])
take('zipper','ZZZIP!',[
  [0,287,'creak',[38,48,87,93,185,266]],
  [247,121,'squeak',[235,404,199],.69],
  [442,56,'bark',[161,58],.64]
])
take('question','PRRRT?',[
  [0,223,'loose',[92,64,41,123]],
  [237,187,'reed',[131,161,249,288],.9]
])
take('chair','KREEEAK!',[
  [0,93,'rip',[83,62,48]],
  [80,295,'creak',[36,85,125,103,166,107,51]],
  [386,110,'loose',[117,103,31],.54]
])
take('false_start','PT. PT. PRAAAP!',[
  [0,63,'bark',[101,48],.56],
  [123,48,'bark',[126,57],.52],
  [256,350,'rattle',[109,81,66,62,57,31]],
  [259,357,'rip',[142,96,102,79,33],.58]
])
take('drain','GLUG!',[
  [0,174,'wet',[67,41,43]],
  [174,68,'wet',[154,48],.81],
  [296,100,'wet',[75,48,134],.93],
  [414,52,'bark',[165,33],.79]
],.25)
// Occasional showstoppers. Let the second half sneak up on the listener.
take('cough','AHEM!',[
  [0,81,'bark',[162,57,41]],[121,127,'bark',[133,77,59,42]],
  [393,230,'rip',[49,67,76,51,43]],[717,102,'loose',[71,38,33],.72]
])
take('deflate','FWEEEE...',[
  [0,129,'rip',[69,136,185]],[103,430,'squeak',[219,443,309,417,353,399,336,291],.78],
  [523,326,'reed',[288,244,242,197,98,73],.7],
  [827,192,'loose',[91,76,61,38],.8]
])
take('drumroll','TRRRRR...',[
  [0,273,'rattle',[158,92,73,96,105]],
  [264,182,'rattle',[106,113,101,131]],
  [404,153,'rip',[113,127,109,108]],
  [748,79,'squeak',[454,457,435],.68]
],.17)
take('snore','HRRRNK!',[
  [0,305,'creak',[33,43,48,36,42,59]],[26,285,'bass',[69,55,62,50],.62],
  [328,143,'bark',[71,52,35],.73],
  [605,313,'air',[253,328,324,355,342,287],.57]
])
take('polka','OM PAH!',[
  [0,116,'bass',[82,68,64]],[154,123,'reed',[156,192,196],.81],
  [311,123,'tuba',[73,67,58]],[469,132,'reed',[183,197,185],.81],
  [644,246,'wet',[112,64,52,37]]
])
take('echo','PRRT...?',[
  [0,284,'rip',[113,76,71,82,41]],[387,201,'bark',[144,94,70],.55],
  [691,135,'reed',[190,123,83],.36],[931,76,'squeak',[283,423,249],.35]
],.16)
// One tiny note when empty, short calls and escalating retorts.
take('last_bean','pip.',[[0,58,'air',[89,140],.78],[86,102,'squeak',[270,358,175],.68]],.08,.164)
take('flat','pff...',[[0,163,'air',[211,167,94,61],.74],[192,48,'bark',[67,41],.77]],.07,.175)
take('pip','PIP!',[[0,72,'loose',[130,81]],[63,134,'reed',[149,198,201]]])
take('pop','POP!',[[0,99,'wet',[197,83,69]],[98,138,'bark',[148,226,154]]])
take('answer','PFFFFFFT!',[
  [0,143,'rip',[142,111,99]],[146,146,'rip',[167,144,123]],
  [288,356,'tuba',[196,260,249,248,252,81,42]],
  [611,142,'wet',[66,51,51]]
],.18)
take('flub','phht?',[[0,141,'squeak',[213,171,119]],[166,59,'wet',[88,47]]],.06,.186)
take('counter','PHRRRT!',[[0,102,'bark',[196,83,53]],[80,269,'rip',[138,95,103,51]],[100,266,'wet',[62,84,47],.68]])
// Fart jump
take('rocket','BLAST OFF!',[
  [0,110,'bark',[146,57,43]],[0,380,'bass',[84,44,47,41,60],.9],
  [69,412,'motor',[43,47,53,83,119,167,209]],
  [398,196,'reed',[155,239,328,401],.68]
],.18)
take('slinky','BLAST OFF!',[
  [0,350,'wet',[75,88,106,41,39,51]],
  [0,221,'bass',[74,53,39],.8],
  [206,290,'creak',[68,98,131,174,239,281]],
  [452,153,'air',[269,170,152],.58]
])
take('countdown','BLAST OFF!',[
  [0,190,'bark',[93,57,34]],[103,111,'bark',[128,77]],[208,85,'bark',[160,83]],
  [288,345,'motor',[67,72,128,180,256]],[98,341,'bass',[87,48,42],.47]
])
// Windows up. Rattly little reflections from the upholstery.
take('vinyl','PRRRNK!',[[0,186,'creak',[71,34,73,96]],[129,271,'rip',[88,107,71,43]],[396,108,'squeak',[151,204,166],.5]],.29)
take('seat','FWOOMP!',[[0,394,'bass',[107,61,48,53,43,31]],[57,372,'loose',[69,42,71,53],.75],[489,77,'air',[192,257],.45]],.34)
take('leather','SQUONK!',[[0,123,'rip',[123,82,42]],[104,188,'creak',[50,122,147,105,62]],[331,161,'wet',[73,67,54]]],.25)
// The front edge of a nitrous burst. Make room for the turbine.
take('clutch','BRRRM!',[[0,277,'motor',[53,51,58,77,101,146]],[133,212,'rip',[98,143,166,73]],[373,91,'loose',[82,47]]])
take('v8','BRAAAP!',[[0,411,'rattle',[103,64,68,77,84,97,111]],[0,433,'bass',[67,42,50,58,67,89],.84]])
take('backfire','PA-PA-POW!',[[0,98,'bark',[114,63]],[127,96,'bark',[137,65]],[229,246,'rip',[142,85,84,54,42]],[234,215,'bass',[61,33],.57]])
// The Belch answers from the ring, then the player matches the timing.
take('belch_1','POOT!',[[0,166,'tuba',[104,126,96]],[161,76,'loose',[66,34]]],.18)
take('belch_2','BA-DOOT!',[[0,127,'loose',[112,54]],[153,197,'tuba',[125,165,131]]],.18)
take('belch_3','TRRRAAA!',[[0,129,'rattle',[90,57]],[126,103,'wet',[132,56]],[228,204,'tuba',[174,207,154,86]]],.18)
take('tape','PRRRT! EEP! EEP!',[
  [0,351,'loose',[113,68,51,86,64,38]],
  [4,278,'bass',[61,52,49],.7],
  [442,123,'squeak',[249,398,345],.84],
  [667,124,'squeak',[313,493,279],.76],
  [669,126,'creak',[85,103,41],.34]
])
// Keep the same C3 every time in the rhythm mission.
take('low_c','TOOT!',[[0,349,'melody',[143,130.81,130.81,130.81,130.81]]],.11)
take('march','THE END!',[
  [0,132,'melody',[131,131]],[160,130,'melody',[131,131]],
  [320,279,'melody',[157,175,175]],[640,144,'melody',[221,220]],
  [800,148,'melody',[262,262]],[960,250,'melody',[340,349,349]],
  [1280,141,'melody',[220,220]],[1440,135,'melody',[262,262]],
  [1600,313,'reed',[355,350,315,196,127]],[1882,427,'wet',[97,72,81,61,33]],
  [2500,130,'squeak',[278,410,385],.8]
],.17)

function save(){
  const list=[]
  const buffers=[]
  let cursor=0
  for(const [id,{pcm,caption}] of cuts){
    const n=pcm.length/2
    list.push('\t&"'+id+'": Vector2i('+cursor+', '+n+'),')
    buffers.push(pcm)
    cursor+=n
  }
  const source=['extends RefCounted','','# Generated by docs/raspberry-studio.cjs. Cuts are [start frame, length].','const CUTS := {',
    ...list, '}', '', 'const CAPTIONS := {', ...[...cuts].map(([id,clip])=>'\t&"'+id+'": '+JSON.stringify(clip.caption)+','), '}', ''].join('\n')
  const archive=path.join(root,'.build-tools','legacy-raspberries')
  fs.mkdirSync(archive,{recursive:true})
  fs.writeFileSync(path.join(archive,'raspberry_bank.gd'),source)
  fs.writeFileSync(path.join(archive,'raspberries.wav'),wav(Buffer.concat(buffers)))
  console.log('Baked',cuts.size,'original comic cues,',(cursor/hz).toFixed(3),'seconds,',2*cursor,'bytes')
}
if(require.main===module)save()
module.exports={hz,cuts,wav,frames}
