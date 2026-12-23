// Three original call-and-response gags for boats in Gas City.
// Run 'node docs/marine-horns.cjs' after changing the raspberry bank.
const {hz,frames,cuts,wav}=require('./raspberry-studio.cjs')
const fs=require('node:fs'),path=require('node:path')
const assert=require('node:assert/strict')
const tau=2*Math.PI
const smooth=x=>x<0?0:x>1?1:x*x*(3-2*x)
const sounds=[]
function reply(notes,rasps){
  const out=new Float64Array(frames(2650))
  for(const [at,len,pitch,fall,gain=1] of notes){
    // A three-chime diaphragm horn. The last note loses pressure.
    for(const [ratio,amp] of [[1,.46],[1.256,.24],[1.496,.34]]){
      let p=0
      for(let j=0;j<frames(len);j++){
        const t=j/hz,k=1000*t/len
        const drop=smooth((k-.48)/.51)
        p+=tau*pitch*ratio*(.95+.05*smooth(t/.068)-fall*drop+.0026*Math.sin(47*t+ratio))/hz
        const env=gain*amp*smooth(t/.042)*smooth((len*.001-t)/.083)
        const breath=(1-.26*drop*fall*(1-Math.sin(119.*t)))
        const buzz=Math.sin(p)+.62*Math.sin(2*p+.31)+.43*Math.sin(3*p)+.21*Math.sin(5*p-.45)+.11*Math.cos(8*p)
        out[j+frames(at)]+=env*breath*Math.tanh(buzz*1.42)
      }
    }
  }
  for(const [at,id,speed,gain] of rasps){
    const clip=cuts.get(id).pcm
    for(let i=0;i*speed<clip.length/2-1;i++){
      const n=Math.floor(i*speed)
      const a=clip.readInt16LE(n*2),b=clip.readInt16LE(n*2+2)
      out[frames(at)+i]+=(a+(b-a)*(i*speed-n))*gain/32768
    }
  }
  let peak=0,smear=0
  for(let i=0;i<out.length;i++){
    const distant=(out[i-frames(208)]||0)*.21+(out[i-frames(291)]||0)*.117+(out[i-frames(353)]||0)*.064
    smear+=.19*(distant-smear)
    out[i]=Math.tanh(out[i]*1.17+smear)*smooth((out.length-i)/frames(226))
    peak=Math.max(peak,Math.abs(out[i]))
  }
  const pcm=Buffer.alloc(2*out.length)
  assert(Number.isFinite(peak) && peak>.63)
  for(let i=0;i<out.length;i++)pcm.writeInt16LE(Math.round(out[i]*29000/peak),i*2)
  sounds.push(pcm)
}
reply([[0,299,166,.01],[383,701,166,.64]],[[881,'deflate',1.12,1.38],[2030,'pip',1.31,.75]])
reply([[0,846,131,.56]],[[673,'sousaphone',.76,1.44],[1410,'answer',1.21,1.15]])
reply([[0,211,196,.03],[252,227,196,.03],[506,357,147,.43]],[[743,'drumroll',.958,1.44],[1803,'flat',1.03,1.]])
sounds.forEach((pcm,i)=>fs.writeFileSync(path.resolve(__dirname,'../assets/harbor-'+i+'.wav'),wav(pcm)))
if(process.argv.includes('--listen')){
  const joined=Buffer.concat(sounds)
  const preview=Buffer.alloc(Math.floor(joined.length/3/2)*2)
  for(let i=0;i<preview.length;i+=2)preview.writeInt16LE(Math.round((joined.readInt16LE(i*3)+joined.readInt16LE(i*3+2)+joined.readInt16LE(i*3+4))/3),i)
  const w=wav(preview)
  w.writeUInt32LE(hz/3,24)
  w.writeUInt32LE(hz/3*2,28)
  fs.mkdirSync(path.resolve(__dirname,'../.build-tools/breeze'),{recursive:true})
  fs.writeFileSync(path.resolve(__dirname,'../.build-tools/breeze/horns.wav'),w)
}
console.log('Baked',sounds.length,'marine replies')
